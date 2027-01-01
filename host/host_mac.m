#import <AppKit/AppKit.h>
#import <AudioToolbox/AudioToolbox.h>
#import <CoreAudio/CoreAudio.h>
#import <CoreText/CoreText.h>
#import <GameController/GameController.h>
#import <IOKit/hidsystem/IOLLEvent.h>
#import <ImageIO/ImageIO.h>
#import <Metal/Metal.h>
#import <MetalPerformanceShaders/MetalPerformanceShaders.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <os/lock.h>
#import <pthread.h>
#import <stdatomic.h>
#import <sys/stat.h>

#define STB_VORBIS_NO_PUSHDATA_API
#include "pc/stb_vorbis.c"
#undef L
#undef C
#undef R
#include "film.c"
#include "sounds/clips.h"

enum { ATLAS = 2048, RING = 1024, FLIGHT = 3, SLOTS = 8192, TAPE = 1 << 17, CHUNK = 4096, SLICE = 256, VOICES = 48, QUEUE = 64, SAMPLES = 1024, LOOPS = 4, TAPS = 1024, LATEST = 16, PICTURES = 2048, THUMBS = 48, THUMB_SIDE = 640, READERS = 6, TALLEST = 16384, DUSK_W = 320, DUSK_H = 200 };
enum { HANGS, HUNG, TORN };
static const double LONGEST = 120.0, IDLE = 0.5;
enum { NOTHING = 7, FILED = 48 };
enum { TICKED = 1, TOUCHED = 2, CLOSED = 4 };
@interface NSWindow (Confined)
@property(nonatomic) NSRect mouseConfinementRect;
@end

static const double LIGHTS_WIDE = 80.0, LIGHTS_TALL = 28.0;

enum { MOVED = 1, PRESSED = 2, RELEASED = 3, SCROLLED = 4, LOST = 5, TYPED = 6, GAINED = 7, CHORD = 8 };
enum { MOUSE_LEFT = 1000, MOUSE_RIGHT = 1001 };
enum { ALT = 1, CTRL = 2, SHIFT = 4 };
enum { BACKSPACE = 51, DELETE = 117, KEY_A = 0, KEY_X = 7, KEY_C = 8, KEY_V = 9, LEFT_ARROW = 123, RIGHT_ARROW = 124, PASTED = 256 };
enum { BOX = 0, COVER = 3, ARC = 4, RAMP = 6, PICTURE = 7, TORCH = 8, FILM = 9, THUMB = 10, RIBBON = 13, GORE = 15, CAPSULE = 20, BODY = 21, SHAPES = 22 };
static const float BROAD = 1.0f / 256.0f;
enum { EMPTY, WANTED, BUSY, SHOWN, BROKEN };
static const double WIDE = 1280.0, TALL = 800.0;

static const uint8_t REGULAR[] = {
#embed "pc/montserrat-regular.ttf"
};
static const uint8_t SEMIBOLD[] = {
#embed "pc/montserrat-semibold.ttf"
};
static const uint8_t HEAVY[] = {
#embed "pc/montserrat-heavy.ttf"
};
static const uint8_t ICONS[] = {
#embed "pc/icons.ttf"
};

typedef struct { float x, y, w, h, p[4]; uint32_t fill, edge, kind; float q, turn, wider, taller, hub[2]; } Inst;
typedef struct { double at; float x, y; uint32_t kind, code; } Touch;
typedef struct { float u, v, w, h, dx, dy, step, pad; } Slot;
typedef struct { float w, h, scale, pad; } Room;
typedef struct { double photon_ms, sound_ms, gpu_ms, lead_ms; uint32_t photons, sounds, frames, stalls; } Report;
typedef struct { float size[2]; float scale, fade; float now[2]; float was[2]; float film[2]; } View;

static NSString *const SHADER = @"#include <metal_stdlib>\n"
"using namespace metal;\n"
"constant uint only [[function_constant(0)]];\n"
"constant bool alone = is_function_constant_defined(only);\n"
"struct Inst { packed_float4 rect; packed_float4 p; uint fill; uint edge; uint kind; float q; float turn; packed_float2 more; packed_float2 hub; };\n"
"struct View { float2 size; float scale; float fade; float2 now; float2 was; float2 film; };\n"
"struct V { float4 at [[position]]; float2 local; float2 half_size [[flat]]; float4 p [[flat]]; float4 fill [[flat]]; float4 edge [[flat]]; float2 uv; uint kind [[flat]]; float q [[flat]]; };\n"
"struct Out { float4 colour [[color(0)]]; float mask [[color(1)]]; };\n"
"static float4 tint(uint c) { return float4((c >> 16) & 255, (c >> 8) & 255, c & 255, c >> 24) / 255.0; }\n"
"vertex V stage(uint vid [[vertex_id]], uint iid [[instance_id]], const device Inst *all [[buffer(0)]], constant View &view [[buffer(1)]]) {\n"
"  Inst i = all[iid];\n"
"  float2 corner = float2(vid & 1, vid >> 1);\n"
"  float4 r = i.rect;\n"
"  float2 lo = r.xy, hi = r.xy + r.zw;\n"
"  float grow = 1.0 / view.scale;\n"
"  if (i.kind == 20) { float reach = i.q + 3.0 / view.scale; lo = min(r.xy, r.zw) - reach; hi = max(r.xy, r.zw) + reach; grow = 0.0; }\n"
"  if (i.kind == 0) grow += i.p[2];\n"
"  if (i.kind == 2 || i.kind == 7 || i.kind == 13) grow = 0.0;\n"
"  float2 mid = (lo + hi) * 0.5, half_size = (hi - lo) * 0.5;\n"
"  float2 local = (corner * 2.0 - 1.0) * (half_size + grow);\n"
"  float2 at = mid + (i.kind == 7 || i.kind == 11 ? float2(cos(i.p[0]) * local.x - sin(i.p[0]) * local.y, sin(i.p[0]) * local.x + cos(i.p[0]) * local.y) : local);\n"
"  if (i.kind == 0 || i.kind == 3 || i.kind == 6 || i.kind == 10) at.x -= i.p[3] * local.y;\n"
"  if (i.kind == 2) at.x -= i.q * local.y;\n"
"  float2 arm = (at - i.hub) * (1.0 + i.more);\n"
"  at = i.hub + float2(cos(i.turn) * arm.x - sin(i.turn) * arm.y, sin(i.turn) * arm.x + cos(i.turn) * arm.y);\n"
"  V o;\n"
"  o.at = float4(at.x / view.size.x * 2.0 - 1.0, 1.0 - at.y / view.size.y * 2.0, 0.0, 1.0);\n"
"  o.local = i.kind == 20 ? at : local;\n"
"  o.half_size = half_size;\n"
"  o.p = i.kind == 20 ? float4(r) : float4(i.p);\n"
"  o.fill = tint(i.fill);\n"
"  o.edge = tint(i.edge);\n"
"  o.uv = i.kind == 2 ? (float2(i.p[0], i.p[1]) + corner * float2(i.p[2], i.p[3])) / 2048.0 : i.kind == 13 ? float2(corner.x, mix(i.p[0], i.p[1], corner.y)) : corner;\n"
"  o.kind = i.kind;\n"
"  o.q = i.q;\n"
"  return o;\n"
"}\n"
"static float box(float2 p, float2 b, float r) { float2 q = abs(p) - b + r; return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r; }\n"
"static float leg(float2 p, float2 a, float2 b) { float2 d = b - a; float t = saturate(dot(p - a, d) / max(dot(d, d), 1e-6)); return length(p - a - d * t); }\n"
"static float2 filling(float2 uv, float2 room, float2 image) { float2 k = room / image; float2 part = k / max(k.x, k.y); return (uv - 0.5) * part + 0.5; }\n"
"static float4 over(float4 c, float a) { a *= c.a; return float4(c.rgb * a, a); }\n"
"static float speck(float seed, float j, float k) { return fract(sin(seed * 12.9898 + j * 78.233 + k * 37.719) * 43758.5453); }\n"
"static float4 gore(float2 at, float4 p, float reach, float4 ink, float px) {\n"
"  float r = p.x, part = p.y, seed = p.z, flown = 1.0 - exp(-5.5 * part), fast = exp(-6.0 * part), left = 1.0 - part * part * part;\n"
"  float2 seat = at - float2(0.0, r * 1.6 * part * part), rise = 0.0;\n"
"  float3 mass = 0.0;\n"
"  float turn = atan2(seat.y, seat.x) * 2.8647890, wide = asin(min(1.0, 0.92 * r / max(length(seat), 1e-4))) * 2.8647890;\n"
"  int from = length(seat) > 0.92 * r ? int(ceil(turn - wide - 1.7)) : 0, to = part <= 0.0 ? from : length(seat) > 0.92 * r ? int(floor(turn + wide)) + 1 : 18;\n"
"  for (int j = from; j <= to; j++) {\n"
"    float size = r * (1.0 - smoothstep(0.0, 0.34, part));\n"
"    float2 d = at;\n"
"    if (j < to) {\n"
"      float k = float((j + 36) % 18), luck = speck(seed, k, 3.0), far = r * reach * (0.25 + 0.95 * speck(seed, k, 2.0)) * (1.15 - 0.45 * luck), tail = far * fast * 1.1 * flown * (1.0 + part * 2.0);\n"
"      float2 way = float2(cos((k + 1.7 * speck(seed, k, 1.0)) / 2.8647890), sin((k + 1.7 * speck(seed, k, 1.0)) / 2.8647890));\n"
"      d = seat - way * (r * 0.5 + far * flown);\n"
"      float back = clamp(-dot(d, way), 0.0, tail);\n"
"      d += way * back;\n"
"      size = r * (0.11 + 0.34 * luck * luck * luck) * sqrt(left) * min(1.0, 0.5 + part * 7.0) * (1.0 - 0.5 * back / max(tail, r * 0.3));\n"
"    }\n"
"    float w = 1.0 - dot(d, d) / (4.0 * max(size * size, 1e-4));\n"
"    if (w <= 0.0 || size < px * 0.4) continue;\n"
"    mass += w * w * w * float3(1.0, size * size, size * size * size);\n"
"    rise -= 1.5 * w * w * d / (size * size);\n"
"  }\n"
"  float cover = clamp((mass.x - 0.4219) / max(length(rise) * px, 1e-4) + 0.5, 0.0, 1.0);\n"
"  if (cover <= 0.0) return 0.0;\n"
"  float deep = mass.z / max(mass.y, 1e-4), root = pow(mass.x, 1.0 / 3.0), dome = sqrt(max(4.0 * root - 3.0, 0.0025));\n"
"  float2 lean = -deep * rise * (mass.x < 1.0 ? 2.0 / (3.0 * root * root * dome) : 0.32 / mass.x);\n"
"  float3 n = normalize(float3(lean, 1.0));\n"
"  float lit = saturate(dot(n, float3(-0.433, -0.674, 0.597))), edge = 1.0 - n.z;\n"
"  float3 c = ink.rgb * mix(0.24, 1.0, lit * 0.88 + 0.12);\n"
"  c += mix(ink.rgb, float3(1.0), 0.15) * pow(edge, 2.6) * saturate(n.y * 0.7 + 0.35) * 0.75;\n"
"  c *= 1.0 - 0.45 * pow(edge, 6.0) * saturate(-n.y);\n"
"  float2 pane = abs(float2(0.86 * (n.x + 0.36) + 0.5 * (n.y + 0.46), 0.86 * (n.y + 0.46) - 0.5 * (n.x + 0.36))) - float2(0.17, 0.085);\n"
"  float arc = (1.0 - smoothstep(0.03, 0.1, abs(length(n.xy) - 0.8))) * smoothstep(0.8, 0.98, dot(normalize(n.xy + 0.0001), float2(0.62, 0.78)));\n"
"  c = mix(c, float3(1.0, 0.97, 0.96), 0.94 * (1.0 - smoothstep(0.0, 0.055, max(pane.x, pane.y))));\n"
"  c += float3(1.0, 0.62, 0.6) * arc * 0.5;\n"
"  return over(float4(saturate(c), ink.a), cover);\n"
"}\n"
"static float3 hazed(texture2d<float> sharp, texture2d<float> soft, sampler s, float2 at, float k) {\n"
"  float want = k * float(max(soft.get_width(), soft.get_height())) * 0.022;\n"
"  float3 c = want < 1.0 ? sharp.sample(s, at).rgb : float3(0.0);\n"
"  return want > 0.0 ? mix(c, soft.sample(s, at, level(log2(max(want, 1.0)))).rgb, min(want, 1.0)) : c;\n"
"}\n"
"fragment float4 paint(V v [[stage_in]], constant View &view [[buffer(1)]], texture2d<float> atlas [[texture(0)]], texture2d<float> now [[texture(1)]], texture2d<float> now_soft [[texture(2)]], texture2d<float> was [[texture(3)]], texture2d<float> was_soft [[texture(4)]], texture2d<float> picture [[texture(5)]], texture2d<float> film [[texture(6)]]) {\n"
"  constexpr sampler s(filter::linear, mip_filter::linear, address::clamp_to_edge);\n"
"  float px = 1.0 / view.scale;\n"
"  uint kind = alone ? only : v.kind;\n"
"  if (kind == 2) return over(v.fill, atlas.sample(s, v.uv).r);\n"
"  if (kind == 7) {\n"
"    if (v.p.w > v.p.z && (v.at.x < v.p.z * view.scale || v.at.x > v.p.w * view.scale)) return float4(0.0);\n"
"    float4 c = picture.sample(s, v.uv, bias(-0.5));\n"
"    return float4(c.rgb * v.fill.rgb, c.a * v.p.y) * v.fill.a;\n"
"  }\n"
"  if (kind == 13) {\n"
"    float4 c = picture.sample(s, v.uv, bias(-0.5)), k = mix(v.fill, v.edge, v.local.y / v.half_size.y * 0.5 + 0.5);\n"
"    return float4(c.rgb * k.rgb, c.a * v.p.z) * k.a;\n"
"  }\n"
"  if (kind == 8) {\n"
"    float d = length(v.local + v.half_size - v.p.xy);\n"
"    return float4(0.0, 0.0, 0.0, mix(smoothstep(v.p.z, v.p.z * 1.4, d), 1.0, v.p.w));\n"
"  }\n"
"  if (kind == 9) return over(float4(film.sample(s, filling(v.uv, v.half_size * 2.0, view.film)).rgb * v.fill.rgb, v.fill.a), 1.0);\n"
"  if (kind == 3) {\n"
"    float2 room = v.half_size * 2.0;\n"
"    float3 c = hazed(now, now_soft, s, filling(v.uv, room, view.now), v.p.y);\n"
"    if (view.fade < 1.0) c = mix(hazed(was, was_soft, s, filling(v.uv, room, view.was), v.p.y), c, view.fade);\n"
"    float d = box(v.local, v.half_size, v.p.x);\n"
"    return over(float4(c * v.fill.rgb, v.fill.a), saturate(0.5 - d / px));\n"
"  }\n"
"  if (kind == 4) {\n"
"    float r = v.half_size.x - v.p.z * 0.5;\n"
"    float turn = fract((precise::atan2(v.local.x, -v.local.y) / 6.2831853) - v.p.x + 1.0);\n"
"    float d = abs(length(v.local) - r) - v.p.z * 0.5;\n"
"    float ends = v.p.y >= 1.0 ? 1.0 : saturate(0.5 + min(turn, v.p.y - turn) * 6.2831853 * r / px);\n"
"    return over(mix(v.fill, v.edge, turn), saturate(0.5 - d / px) * ends);\n"
"  }\n"
"  if (kind == 5) {\n"
"    float c = cos(v.p.x), n = sin(v.p.x);\n"
"    float2 p = float2(c * v.local.x + n * v.local.y, c * v.local.y - n * v.local.x);\n"
"    float k = v.half_size.x * (1.0 - v.p.w);\n"
"    p.y = abs(p.y);\n"
"    float d = leg(p, float2(k * 0.38, 0.0), float2(-k * 0.3, k * 0.66)) - v.p.y * 0.5;\n"
"    return over(v.fill, saturate(0.5 - d / max(px, v.p.z)));\n"
"  }\n"
"  if (kind == 6) return over(mix(v.fill, v.edge, v.p.x > 0.5 ? v.uv.x : v.uv.y), saturate(0.5 - box(v.local, v.half_size, min(v.p.y, min(v.half_size.x, v.half_size.y))) / px));\n"
"  float wider = v.half_size.x + abs(v.p.w) * v.half_size.y;\n"
"  if (kind == 10) return over(float4(picture.sample(s, filling(float2((v.local.x - v.p.w * v.local.y) / wider * 0.5 + 0.5, v.uv.y), float2(wider, v.half_size.y), float2(v.p.y, 1.0)), bias(-0.5)).rgb * v.fill.rgb, v.fill.a), saturate(0.5 - box(v.local, v.half_size, v.p.x) / px));\n"
"  if (kind == 12) {\n"
"    float y = clamp(v.local.y / v.half_size.y, -1.0, 1.0);\n"
"    float f = abs(v.local.x) - v.half_size.x * 1.299 * (1.0 + y) * sqrt((1.0 - y) * 0.5);\n"
"    return over(mix(v.fill, v.edge, v.uv.y), saturate(0.5 - f / max(fwidth(f), 1e-4)));\n"
"  }\n"
"  if (kind == 14) {\n"
"    float f = max((abs(v.local.x) * 2.0 * v.half_size.y - v.half_size.x * (v.local.y + v.half_size.y)) / length(float2(v.half_size.x, 2.0 * v.half_size.y)), v.local.y - v.half_size.y);\n"
"    return over(v.fill, saturate(0.5 - f / px) - (v.p.x > 0.0 ? saturate(0.5 - (f + v.p.x) / px) : 0.0));\n"
"  }\n"
"  if (alone && kind == 15) return gore(v.local, v.p, v.q, v.fill, px);\n"
"  float d = box(v.local, v.half_size, kind == 11 ? 0.0 : min(v.p.x, min(v.half_size.x, v.half_size.y)));\n"
"  if (kind == 11) return over(v.fill, saturate(0.5 - d / px));\n"
"  if (v.p.z > 0.0) { float a = saturate(0.5 - d / (v.p.z * 2.0)); return over(v.fill, a * a * (3.0 - 2.0 * a)); }\n"
"  float cover = saturate(0.5 - d / px);\n"
"  if (v.p.y <= 0.0) return over(v.fill, cover);\n"
"  float inner = saturate(0.5 - (d + v.p.y) / px);\n"
"  return over(v.fill, inner) + over(v.edge, cover - inner);\n"
"}\n"
"fragment Out carve(V v [[stage_in]], constant View &view [[buffer(1)]]) {\n"
"  Out o;\n"
"  o.colour = 0.0;\n"
"  o.mask = saturate(1.0 - leg(v.local, v.p.xy, v.p.zw) / (v.q + 2.0 / view.scale));\n"
"  return o;\n"
"}\n"
"fragment Out settle(V v [[stage_in]], float mask [[color(1)]], constant View &view [[buffer(1)]], texture2d<float> picture [[texture(5)]]) {\n"
"  constexpr sampler s(filter::linear, mip_filter::linear, address::clamp_to_edge);\n"
"  float px = 1.0 / view.scale, r = v.p.x;\n"
"  float d = (1.0 - mask) * (r + 2.0 * px);\n"
"  float cover = saturate(0.5 - (d - r) / px);\n"
"  float inner = saturate(0.5 - (d - r + v.p.y) / px);\n"
"  float4 fill = v.fill;\n"
"  fill.rgb *= 1.0 + 0.55 * (1.0 - saturate(d / r));\n"
"  Out o;\n"
"  o.colour = (over(fill, inner) + over(v.edge, cover - inner)) * v.q;\n"
"  if (v.p.z > 0.0) {\n"
"    float4 c = picture.sample(s, float2(0.5, d / r), level(log2(max(float(picture.get_height()) * px / r, 1.0)))), rim = over(v.edge, cover - inner);\n"
"    o.colour = (rim + float4(c.rgb * v.fill.rgb, c.a) * v.fill.a * cover * (1.0 - rim.a)) * v.q;\n"
"  }\n"
"  o.mask = 0.0;\n"
"  return o;\n"
"}\n";

@interface Stage : NSView
@end
@interface Boss : NSObject <NSApplicationDelegate, NSWindowDelegate>
@end

static const float HAZE = 1.7f;

typedef struct { uint64_t key; Slot slot; } Kept;

static struct {
    id<MTLDevice> device;
    id<MTLCommandQueue> queue;
    id<MTLRenderPipelineState> paint, carve, settle, alone[SHAPES];
    dispatch_semaphore_t flight;
    dispatch_source_t term;
    id<MTLBuffer> buffers[FLIGHT];
    uint32_t turn;
    id<MTLTexture> atlas, mask, target, now, now_soft, was, was_soft, films[FLIGHT];
    uint32_t film;
    double cover_at;
    uint32_t cover_want;
    uint32_t pen_x, pen_y, shelf;
    Kept kept[SLOTS];
    uint32_t kept_len;
    NSWindow *window;
    Stage *view;
    CAMetalLayer *layer;
    CADisplayLink *link;
    double next, screen;
    uint32_t times, most, sync;
    bool whole;
    double due, tap;
    char *still;
    _Atomic uint32_t stilled;
    bool aiming, grabbed, veiled, confined;
    NSCursor *unseen;
    float sense;
    NSPoint spot;
    double raw_at;
    id<MTLTexture> pictures[PICTURES];
    Room sizes[PICTURES];
    uint8_t hung[PICTURES];
    uint32_t raw[PICTURES];
    uint32_t pictures_len, pictures_turn, raw_len;
    NSOperationQueue *readers;
    Boss *boss;
    NSMutableArray<NSURL *> *brought;
    Touch touches[RING];
    uint32_t head, tail, flags, buttons;
    float scale;
    double zoom, small;
    os_unfair_lock lock;
    Report report;
    double photons[TAPS], gpu_sum, lead_sum;
    uint32_t leads;
} g = { .lock = OS_UNFAIR_LOCK_INIT, .scale = 2.0f, .zoom = 1.0, .small = 1.0 };

typedef struct { char *path; uint64_t used; double at; void *skin; uint32_t state; } Thumb;

static struct {
    Thumb all[THUMBS];
    os_unfair_lock lock;
    dispatch_queue_t work;
    uint64_t frame;
} t = { .lock = OS_UNFAIR_LOCK_INIT };

typedef struct { uint32_t id; float gain, pan; double at; uint32_t scene; double rate; } Shot;
typedef struct { float cut; double z[2][2]; } Sieve;
typedef struct { const float *data; uint32_t len; double at; float left, right; uint32_t scene; double rate; } Voice;
typedef struct { _Atomic uint32_t id; _Atomic float gain, pan; uint32_t now, at; float level; } Loop;
typedef struct { float *in, *tail, *jolt; size_t have, room, felt; int64_t base, hop, lap, seek, spare; double song, slow, fast; bool warm; } Stretch;
typedef struct { float in[(CHUNK + 8) * 2]; size_t have; double at; } Glide;

static struct {
    AudioUnit unit;
    double rate, latency;
    pthread_t worker;
    bool working, alive;
    atomic_bool stop, ended;
    char *path;
    double from, pitch, tempo, now, last, song;
    double sinks, afloat, part;
    _Atomic double want;
    bool live, bends;
    float *tape;
    double *pace;
    _Atomic uint64_t wrote, read;
    int64_t pos;
    bool rolling;
    atomic_bool ready;
    os_unfair_lock lock;
    _Atomic uint32_t seq;
    double mark_host, mark_ms, mark_speed;
    bool mark_rolling;
    _Atomic float music, master, haste;
    float mastered;
    float music_now;
    _Atomic float veil_low, veil_high;
    Sieve low, high;
    float *samples[SAMPLES];
    os_unfair_lock shelf;
    uint32_t lengths[SAMPLES], samples_len;
    Loop loops[LOOPS];
    Shot shots[QUEUE];
    _Atomic uint32_t shot_head, shot_tail, scene;
    Voice voices[VOICES];
    _Atomic uint32_t stalls, heard;
    _Atomic uint64_t heard_us;
} a = { .lock = OS_UNFAIR_LOCK_INIT, .shelf = OS_UNFAIR_LOCK_INIT, .music = 1.0f, .veil_low = 22049.0f, .low = { .cut = 22049.0f }, .pitch = 1.0, .tempo = 1.0, .now = 1.0, .last = 1.0, .mark_speed = 1.0, .samples_len = FILED, .scene = 1 };

enum { SCAN_RATE = 16000, SCAN_STEP = 64 };

typedef struct { uint32_t turn; char path[]; } Scan;

static struct {
    os_unfair_lock lock;
    _Atomic uint32_t turn;
    float *peaks;
    uint32_t len;
} w = { .lock = OS_UNFAIR_LOCK_INIT };

double bc_now(void) { return CACurrentMediaTime(); }

int64_t bc_wall(void) { return time(NULL); }

int64_t bc_zone(void) { return NSTimeZone.localTimeZone.secondsFromGMT; }

static void push(Touch t) {
    uint32_t next = (g.head + 1) % RING;
    if (next == g.tail) return;
    g.touches[g.head] = t;
    g.head = next;
    g.flags |= TOUCHED;
}

static void poke(void) {
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0] atStart:NO];
}

static void travel(float dx, float dy) {
    g.spot.x = MAX(0.0, MIN(g.view.bounds.size.width, g.spot.x + dx * g.sense));
    g.spot.y = MAX(0.0, MIN(g.view.bounds.size.height, g.spot.y + dy * g.sense));
}

static void hear_mouse(GCMouse *mouse) {
    mouse.mouseInput.mouseMovedHandler = ^(GCMouseInput *input, float dx, float dy) {
        if (!g.grabbed) return;
        g.raw_at = bc_now();
        travel(dx, -dy);
        push((Touch){ g.raw_at, (float)(g.spot.x / g.zoom), (float)(g.spot.y / g.zoom), MOVED, 0 });
        poke();
    };
}

static void hear_mice(void) {
    for (GCMouse *mouse in GCMouse.mice) hear_mouse(mouse);
    [NSNotificationCenter.defaultCenter addObserverForName:GCMouseDidConnectNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *n) { hear_mouse(n.object); }];
}

static NSPoint pointer_spot(void) { return [g.view convertPoint:[g.window convertPointFromScreen:NSEvent.mouseLocation] fromView:nil]; }

static bool on_lights(NSPoint p) { return (g.window.styleMask & NSWindowStyleMaskFullScreen) == 0 && p.y < LIGHTS_TALL && p.x < LIGHTS_WIDE; }

static void hem_in(void) {
    if ([g.window respondsToSelector:@selector(setMouseConfinementRect:)]) g.window.mouseConfinementRect = g.confined ? [g.view convertRect:g.view.bounds toView:nil] : NSZeroRect;
}

static NSCursor *unseen(void) {
    if (!g.unseen) {
        NSBitmapImageRep *bits = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:16 pixelsHigh:16 bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:64 bitsPerPixel:32];
        memset(bits.bitmapData, 0, 16 * 64);
        NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(16, 16)];
        [image addRepresentation:bits];
        g.unseen = [[NSCursor alloc] initWithImage:image hotSpot:NSZeroPoint];
    }
    return g.unseen;
}

static void put_pointer(NSPoint spot) {
    NSPoint p = [g.window convertPointToScreen:[g.view convertPoint:spot toView:nil]];
    CGWarpMouseCursorPosition(CGPointMake(p.x, NSMaxY(NSScreen.screens.firstObject.frame) - p.y));
}

static void let_go(void) {
    if (g.aiming) [NSCursor unhide];
    g.aiming = false;
    if (!g.grabbed) return;
    g.grabbed = false;
    put_pointer(g.spot);
    CGAssociateMouseAndMouseCursorPosition(true);
}

static void forget_glyphs(void) {
    g.kept_len = 0;
    memset(g.kept, 0, sizeof g.kept);
}

@implementation Stage
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)acceptsFirstMouse:(NSEvent *)e { return YES; }
- (void)fit {
    double points = self.window.backingScaleFactor;
    NSSize size = self.bounds.size;
    g.layer.contentsScale = points;
    g.layer.drawableSize = CGSizeMake(size.width * points, size.height * points);
    g.zoom = MAX(0.25, floor(MIN(size.width / WIDE, size.height / TALL) * g.small * 64.0) / 64.0);
    if (g.scale != (float)(points * g.zoom)) forget_glyphs();
    g.scale = (float)(points * g.zoom);
    hem_in();
}
- (void)resetCursorRects {
    if (!g.veiled) return;
    bool whole = g.window.styleMask & NSWindowStyleMaskFullScreen;
    NSRect all = self.bounds;
    double high = whole ? 0.0 : LIGHTS_TALL;
    [self addCursorRect:NSMakeRect(0, high, all.size.width, all.size.height - high) cursor:unseen()];
    if (!whole) [self addCursorRect:NSMakeRect(LIGHTS_WIDE, 0, all.size.width - LIGHTS_WIDE, high) cursor:unseen()];
}
- (void)setFrameSize:(NSSize)size {
    [super setFrameSize:size];
    [self fit];
}
- (void)viewDidChangeBackingProperties {
    [super viewDidChangeBackingProperties];
    [self fit];
}
- (void)pace {
    float most = self.window.screen.maximumFramesPerSecond;
    float pace = NSApp.active ? most : MIN(most, 60.0f);
    if (most > 0.0f) g.link.preferredFrameRateRange = CAFrameRateRangeMake(MIN(60.0f, pace), pace, pace);
    g.screen = most > 0.0f ? most : 60.0;
    bool linked = g.sync == 1 || (!g.sync && g.times == 1);
    g.link.paused = !linked;
    g.layer.displaySyncEnabled = g.sync || (linked && g.whole);
    g.layer.maximumDrawableCount = linked || g.sync ? 3 : 2;
}
- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)drag { return NSDragOperationCopy; }
- (BOOL)performDragOperation:(id<NSDraggingInfo>)drag {
    [g.brought addObjectsFromArray:[drag.draggingPasteboard readObjectsForClasses:@[ NSURL.class ] options:@{ NSPasteboardURLReadingFileURLsOnlyKey : @YES }]];
    g.flags |= TOUCHED;
    poke();
    return YES;
}
- (void)tick:(CADisplayLink *)link {
    g.due = link.targetTimestamp + link.duration;
    g.flags |= TICKED;
    poke();
}
@end

@implementation Boss
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)app {
    g.flags |= CLOSED;
    poke();
    return NSTerminateCancel;
}
- (void)application:(NSApplication *)app openURLs:(NSArray<NSURL *> *)urls {
    [g.brought addObjectsFromArray:urls];
    g.flags |= TOUCHED;
    poke();
}
- (void)applicationDidBecomeActive:(NSNotification *)n { [g.view pace]; }
- (void)applicationDidResignActive:(NSNotification *)n { [g.view pace]; }
- (void)applicationDidChangeScreenParameters:(NSNotification *)n { [g.view pace]; }
- (void)windowDidChangeScreen:(NSNotification *)n { [g.view pace]; }
- (BOOL)windowShouldClose:(NSWindow *)w {
    g.flags |= CLOSED;
    poke();
    return NO;
}
- (void)windowDidEnterFullScreen:(NSNotification *)n {
    g.whole = true;
    [g.view pace];
}
- (void)windowWillExitFullScreen:(NSNotification *)n {
    g.whole = false;
    [g.view pace];
}
- (void)windowDidResignKey:(NSNotification *)n {
    g.buttons = 0;
    let_go();
    push((Touch){ .at = bc_now(), .kind = LOST });
    poke();
}
- (void)windowDidBecomeKey:(NSNotification *)n {
    push((Touch){ .at = bc_now(), .kind = GAINED });
    poke();
}
@end

static id<MTLTexture> flat_texture(MTLPixelFormat format, NSUInteger w, NSUInteger h, bool mips, MTLTextureUsage usage, MTLStorageMode mode) {
    MTLTextureDescriptor *d = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:format width:w height:h mipmapped:mips];
    d.usage = usage;
    d.storageMode = mode;
    return [g.device newTextureWithDescriptor:d];
}

static id<MTLRenderPipelineState> pipeline(id<MTLLibrary> lib, NSString *name, bool colour, bool mask, uint32_t only) {
    NSError *error = nil;
    MTLFunctionConstantValues *fixed = [MTLFunctionConstantValues new];
    if (only < SHAPES) [fixed setConstantValue:&only type:MTLDataTypeUInt atIndex:0];
    MTLRenderPipelineDescriptor *d = [MTLRenderPipelineDescriptor new];
    d.vertexFunction = [lib newFunctionWithName:@"stage"];
    d.fragmentFunction = [lib newFunctionWithName:name constantValues:fixed error:&error];
    MTLRenderPipelineColorAttachmentDescriptor *c = d.colorAttachments[0], *m = d.colorAttachments[1];
    c.pixelFormat = MTLPixelFormatBGRA8Unorm;
    c.writeMask = colour ? MTLColorWriteMaskAll : MTLColorWriteMaskNone;
    c.blendingEnabled = YES;
    c.sourceRGBBlendFactor = c.sourceAlphaBlendFactor = MTLBlendFactorOne;
    c.destinationRGBBlendFactor = c.destinationAlphaBlendFactor = MTLBlendFactorOneMinusSourceAlpha;
    m.pixelFormat = MTLPixelFormatR16Float;
    m.writeMask = mask ? MTLColorWriteMaskAll : MTLColorWriteMaskNone;
    if (mask && !colour) {
        m.blendingEnabled = YES;
        m.rgbBlendOperation = m.alphaBlendOperation = MTLBlendOperationMax;
        m.sourceRGBBlendFactor = m.sourceAlphaBlendFactor = m.destinationRGBBlendFactor = m.destinationAlphaBlendFactor = MTLBlendFactorOne;
    }
    id<MTLRenderPipelineState> p = [g.device newRenderPipelineStateWithDescriptor:d error:&error];
    if (!p) NSLog(@"%@: %@", name, error);
    return p;
}

static const uint32_t LONE[] = { BOX, COVER, ARC, RAMP, PICTURE, TORCH, FILM, GORE };

static id<MTLRenderPipelineState> pipe_of(const Inst *i, float room) {
    if (i->kind == CAPSULE) return g.carve;
    if (i->kind == BODY) return g.settle;
    bool broad = i->w * (1.0f + i->wider) * i->h * (1.0f + i->taller) > room * BROAD;
    return (broad || i->kind == GORE) && g.alone[i->kind] ? g.alone[i->kind] : g.paint;
}

static void clear_atlas(void) {
    g.atlas = flat_texture(MTLPixelFormatR8Unorm, ATLAS, ATLAS, false, MTLTextureUsageShaderRead, MTLStorageModeShared);
    g.pen_x = g.pen_y = 1;
    g.shelf = 0;
    forget_glyphs();
}

static bool prepare(void) {
    g.device = MTLCreateSystemDefaultDevice();
    if (!g.device) return false;
    g.queue = [g.device newCommandQueue];
    NSError *error = nil;
    id<MTLLibrary> lib = [g.device newLibraryWithSource:SHADER options:nil error:&error];
    if (!lib) {
        NSLog(@"%@", error);
        return false;
    }
    g.paint = pipeline(lib, @"paint", true, false, SHAPES);
    g.carve = pipeline(lib, @"carve", false, true, SHAPES);
    g.settle = pipeline(lib, @"settle", true, true, SHAPES);
    for (size_t i = 0; i < sizeof LONE / sizeof *LONE; i++) if (!(g.alone[LONE[i]] = pipeline(lib, @"paint", true, false, LONE[i]))) return false;
    g.flight = dispatch_semaphore_create(FLIGHT);
    g.now = g.now_soft = g.was = g.was_soft = flat_texture(MTLPixelFormatBGRA8Unorm, 1, 1, false, MTLTextureUsageShaderRead, MTLStorageModeShared);
    uint32_t dark = 0xFF14141A;
    [g.now replaceRegion:MTLRegionMake2D(0, 0, 1, 1) mipmapLevel:0 withBytes:&dark bytesPerRow:4];
    clear_atlas();
    return g.paint && g.carve && g.settle;
}

static void make_menu(void) {
    NSMenu *bar = [NSMenu new], *app = [NSMenu new];
    NSMenuItem *slot = [bar addItemWithTitle:@"" action:nil keyEquivalent:@""];
    [app addItemWithTitle:@"Hide" action:@selector(hide:) keyEquivalent:@"h"];
    NSMenuItem *full = [app addItemWithTitle:@"Full Screen" action:@selector(toggleFullScreen:) keyEquivalent:@"f"];
    full.keyEquivalentModifierMask = NSEventModifierFlagCommand | NSEventModifierFlagControl;
    [app addItem:NSMenuItem.separatorItem];
    [app addItemWithTitle:@"Quit" action:@selector(terminate:) keyEquivalent:@"q"];
    slot.submenu = app;
    NSApp.mainMenu = bar;
}

uint32_t bc_open(float w, float h) {
    @autoreleasepool {
        if (!prepare()) return 0;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        g.boss = [Boss new];
        g.brought = [NSMutableArray new];
        NSApp.delegate = g.boss;
        make_menu();
        NSEvent.mouseCoalescingEnabled = NO;
        NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskResizable | NSWindowStyleMaskFullSizeContentView;
        g.window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, w, h) styleMask:style backing:NSBackingStoreBuffered defer:NO];
        g.window.title = @"Bloodbeat";
        g.window.titlebarAppearsTransparent = YES;
        g.window.titleVisibility = NSWindowTitleHidden;
        g.window.collectionBehavior = NSWindowCollectionBehaviorFullScreenPrimary;
        g.window.backgroundColor = NSColor.blackColor;
        g.window.minSize = NSMakeSize(900, 600);
        g.window.acceptsMouseMovedEvents = YES;
        g.window.releasedWhenClosed = NO;
        g.window.delegate = g.boss;
        g.view = [[Stage alloc] initWithFrame:NSMakeRect(0, 0, w, h)];
        g.layer = [CAMetalLayer layer];
        g.layer.device = g.device;
        g.layer.pixelFormat = MTLPixelFormatBGRA8Unorm;
        g.layer.framebufferOnly = YES;
        g.layer.opaque = YES;
        g.view.layer = g.layer;
        g.view.wantsLayer = YES;
        [g.view registerForDraggedTypes:@[ NSPasteboardTypeFileURL ]];
        g.window.contentView = g.view;
        [g.view fit];
        [g.window center];
        [g.window makeKeyAndOrderFront:nil];
        [g.window makeFirstResponder:g.view];
        [NSApp finishLaunching];
        [NSApp activate];
        hear_mice();
        signal(SIGTERM, SIG_IGN);
        g.term = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL, SIGTERM, 0, dispatch_get_main_queue());
        dispatch_source_set_event_handler(g.term, ^{ [NSApp terminate:nil]; });
        dispatch_resume(g.term);
        g.times = 1;
        g.link = [g.view displayLinkWithTarget:g.view selector:@selector(tick:)];
        [g.view pace];
        [g.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
        return 1;
    }
}

uint32_t bc_open_offscreen(uint32_t w, uint32_t h, float scale) {
    if (!prepare()) return 0;
    g.scale = scale;
    g.target = flat_texture(MTLPixelFormatBGRA8Unorm, w, h, false, MTLTextureUsageRenderTarget, MTLStorageModeShared);
    return 1;
}

void bc_alert(const uint8_t *text, size_t len) {
    if (isatty(STDERR_FILENO)) return;
    @autoreleasepool {
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyRegular];
        [NSApp activate];
        NSAlert *alert = [NSAlert new];
        alert.messageText = @"Bloodbeat cannot start";
        alert.informativeText = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
        [alert runModal];
    }
}

void bc_size(Room *out) {
    *out = g.target ? (Room){ g.target.width / g.scale, g.target.height / g.scale, g.scale, 0 } : (Room){ (float)(g.view.bounds.size.width / g.zoom), (float)(g.view.bounds.size.height / g.zoom), g.scale, (g.window.styleMask & NSWindowStyleMaskFullScreen) ? 0.0f : (float)(76.0 / g.zoom) };
}

void bc_aim(uint32_t on, float sense) {
    let_go();
    if (!on || !g.window.isKeyWindow) return;
    g.aiming = true;
    [NSCursor hide];
    g.spot = pointer_spot();
    if (!NSPointInRect(g.spot, NSInsetRect(g.view.bounds, 3, 3))) {
        g.spot = NSMakePoint(NSMidX(g.view.bounds), NSMidY(g.view.bounds));
        put_pointer(g.spot);
    }
    push((Touch){ bc_now(), (float)(g.spot.x / g.zoom), (float)(g.spot.y / g.zoom), MOVED, 0 });
    if (sense <= 0.0f) return;
    g.sense = sense;
    g.grabbed = true;
    CGAssociateMouseAndMouseCursorPosition(false);
}


void bc_veil(uint32_t on) {
    if (g.veiled == (on != 0)) return;
    g.veiled = on;
    [g.window invalidateCursorRectsForView:g.view];
}

uint32_t bc_hovers(void) {
    NSPoint p = pointer_spot();
    return g.window.isKeyWindow && NSPointInRect(p, NSInsetRect(g.view.bounds, 1, 1)) && !on_lights(p);
}

void bc_confine(uint32_t on) {
    g.confined = on;
    hem_in();
}

static uint32_t held_with(NSEvent *e) {
    NSEventModifierFlags f = e.modifierFlags;
    return (f & NSEventModifierFlagOption ? ALT : 0u) | (f & NSEventModifierFlagControl ? CTRL : 0u) | (f & NSEventModifierFlagShift ? SHIFT : 0u);
}

static bool sinks(NSEvent *e) {
    static const uint32_t bits[] = { [56] = 0x2, [58] = 0x20, [59] = 0x1, [60] = 0x4, [61] = 0x40, [62] = 0x2000 };
    return e.modifierFlags & bits[e.keyCode];
}

static void type_out(NSString *text, double at) {
    for (NSUInteger i = 0; i < text.length; i++) {
        unichar c = [text characterAtIndex:i];
        if (c >= 32 && c != 127 && c < 0xD800) push((Touch){ at, 0, 0, TYPED, c });
    }
}

static bool edits(uint32_t key) { return key == KEY_A || key == KEY_X || key == KEY_C || key == LEFT_ARROW || key == RIGHT_ARROW || key == BACKSPACE || key == DELETE; }

static void take(NSEvent *e) {
    NSEventType type = e.type;
    if (type == NSEventTypeApplicationDefined) return;
    Touch t = { .at = e.timestamp };
    bool ours = e.window == g.window;
    if (ours && (type == NSEventTypeKeyDown || type == NSEventTypeKeyUp)) {
        if (type == NSEventTypeKeyDown && (e.modifierFlags & NSEventModifierFlagCommand)) {
            NSString *text = e.keyCode == KEY_V ? [NSPasteboard.generalPasteboard stringForType:NSPasteboardTypeString] : nil;
            if (text) type_out([text substringToIndex:MIN(text.length, PASTED)], t.at);
            else if (edits(e.keyCode)) push((Touch){ t.at, (float)held_with(e), 0, CHORD, e.keyCode });
            else [NSApp sendEvent:e];
            return;
        }
        if (type == NSEventTypeKeyDown && e.isARepeat && e.keyCode < 123 && e.keyCode != BACKSPACE) return;
        t.kind = type == NSEventTypeKeyDown ? PRESSED : RELEASED;
        t.code = e.keyCode;
        t.x = (float)held_with(e);
        push(t);
        if (type == NSEventTypeKeyDown) type_out(e.characters, t.at);
        return;
    }
    if (ours && type == NSEventTypeFlagsChanged) {
        if (e.keyCode == 56 || (e.keyCode >= 58 && e.keyCode <= 62)) push((Touch){ t.at, (float)held_with(e), 0, sinks(e) ? PRESSED : RELEASED, e.keyCode });
        [NSApp sendEvent:e];
        return;
    }
    if (ours && (type == NSEventTypeOtherMouseDown || type == NSEventTypeOtherMouseUp || type == NSEventTypeOtherMouseDragged || type == NSEventTypeMouseMoved || type == NSEventTypeLeftMouseDragged || type == NSEventTypeRightMouseDragged || type == NSEventTypeLeftMouseDown || type == NSEventTypeLeftMouseUp || type == NSEventTypeRightMouseDown || type == NSEventTypeRightMouseUp || type == NSEventTypeScrollWheel)) {
        NSPoint p = [g.view convertPoint:e.locationInWindow fromView:nil];
        if (g.grabbed) {
            bool moved = type == NSEventTypeMouseMoved || type == NSEventTypeLeftMouseDragged || type == NSEventTypeRightMouseDragged || type == NSEventTypeOtherMouseDragged;
            if (moved && bc_now() - g.raw_at < 0.1) return;
            if (moved) travel((float)e.deltaX, (float)e.deltaY);
            p = g.spot;
        }
        t.x = (float)(p.x / g.zoom);
        t.y = (float)(p.y / g.zoom);
        t.kind = MOVED;
        bool down = type == NSEventTypeLeftMouseDown || type == NSEventTypeRightMouseDown || type == NSEventTypeOtherMouseDown;
        bool up = type == NSEventTypeLeftMouseUp || type == NSEventTypeRightMouseUp || type == NSEventTypeOtherMouseUp;
        bool right = type == NSEventTypeRightMouseDown || type == NSEventTypeRightMouseUp;
        bool other = type == NSEventTypeOtherMouseDown || type == NSEventTypeOtherMouseUp;
        bool inside = g.grabbed || (NSPointInRect(p, NSInsetRect(g.view.bounds, 3, 3)) && !on_lights(p));
        if (type == NSEventTypeScrollWheel) {
            t.kind = SCROLLED;
            t.code = (uint32_t)e.hasPreciseScrollingDeltas | (e.modifierFlags & NSEventModifierFlagOption ? 2u : 0u);
            t.x = (float)(e.scrollingDeltaX * (e.hasPreciseScrollingDeltas ? 1.0 : 24.0) / g.zoom);
            t.y = (float)(e.scrollingDeltaY * (e.hasPreciseScrollingDeltas ? 1.0 : 24.0) / g.zoom);
        }
        if (down && inside) t.kind = PRESSED;
        if (up) t.kind = RELEASED;
        if (down || up) t.code = other ? MOUSE_LEFT + (uint32_t)e.buttonNumber : right ? MOUSE_RIGHT : MOUSE_LEFT;
        push(t);
        if (down && inside) return;
    }
    [NSApp sendEvent:e];
}

void bc_frames(uint32_t times, uint32_t most, uint32_t sync) {
    g.times = times;
    g.most = most;
    g.sync = sync;
    [g.view pace];
}

double bc_hertz(void) {
    if (!g.window) return 0.0;
    double rate = g.sync == 2 ? MIN(g.screen * 0.985, MAX(g.screen - 2.0, 1.0)) : g.times ? g.screen * g.times : MAX(g.most, 1);
    return NSApp.active ? rate : MIN(rate, 60.0);
}

uint32_t bc_wait(void) {
    @autoreleasepool {
        double late = bc_now() + IDLE;
        while (!g.flags && bc_now() < late) {
            double left = !g.link.paused ? INFINITY : g.window.occlusionState & NSWindowOcclusionStateVisible ? g.next - bc_now() : 0.25;
            if (left <= 0.0) {
                g.next = MAX(g.next + 1.0 / bc_hertz(), bc_now());
                g.due = bc_now() + (g.whole ? 0.5 : 1.5) / g.screen;
                g.flags |= TICKED;
            } else if (left < 0.002) usleep((useconds_t)(left * 1e6));
            NSDate *until = left < 0.002 ? nil : [NSDate dateWithTimeIntervalSinceNow:MIN(left, IDLE) - 0.001];
            NSEvent *e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:until inMode:NSDefaultRunLoopMode dequeue:YES];
            while (e) {
                take(e);
                e = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:nil inMode:NSDefaultRunLoopMode dequeue:YES];
            }
        }
        uint32_t flags = g.flags;
        g.flags = 0;
        return flags;
    }
}

uint32_t bc_event(Touch *out) {
    if (g.head == g.tail) return 0;
    *out = g.touches[g.tail];
    g.tail = (g.tail + 1) % RING;
    if (out->kind == PRESSED && g.tap == 0.0) g.tap = out->at;
    return 1;
}

double bc_due(void) { return g.due; }

static uint32_t shown_in(const Inst *i) { return i->kind == PICTURE || i->kind == RIBBON ? (uint32_t)i->q : i->kind == BODY && i->p[2] > 0.0f ? (uint32_t)i->p[3] : i->kind == THUMB ? PICTURES + (uint32_t)i->q : UINT32_MAX; }

static id<MTLTexture> picture_of(uint32_t shown) { return shown < g.pictures_len ? g.pictures[shown] : shown >= PICTURES && shown < PICTURES + THUMBS ? (__bridge id<MTLTexture>)t.all[shown - PICTURES].skin : nil; }

static bool write_image(id<MTLTexture> from, const char *path) {
    size_t w = from.width, h = from.height;
    uint8_t *bits = malloc(w * h * 4);
    [from getBytes:bits bytesPerRow:w * 4 fromRegion:MTLRegionMake2D(0, 0, w, h) mipmapLevel:0];
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef c = CGBitmapContextCreate(bits, w, h, 8, w * 4, space, kCGImageAlphaNoneSkipFirst | (CGBitmapInfo)kCGBitmapByteOrder32Little);
    CGImageRef image = CGBitmapContextCreateImage(c);
    bool jpg = [@(path) hasSuffix:@".jpg"];
    CGImageDestinationRef to = CGImageDestinationCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:@(path)], jpg ? CFSTR("public.jpeg") : CFSTR("public.png"), 1, NULL);
    bool ok = false;
    if (to) {
        CGImageDestinationAddImage(to, image, jpg ? (__bridge CFDictionaryRef) @{ (id)kCGImageDestinationLossyCompressionQuality : @0.92 } : NULL);
        ok = CGImageDestinationFinalize(to);
        CFRelease(to);
    }
    CGImageRelease(image);
    CGContextRelease(c);
    CGColorSpaceRelease(space);
    free(bits);
    return ok;
}

void bc_draw(const Inst *items, size_t n, uint32_t clear) {
    @autoreleasepool {
        t.frame++;
        CGSize size = g.layer.drawableSize;
        id<MTLTexture> still = g.still && !g.target ? flat_texture(MTLPixelFormatBGRA8Unorm, (NSUInteger)size.width, (NSUInteger)size.height, false, MTLTextureUsageRenderTarget, MTLStorageModeShared) : nil;
        id<CAMetalDrawable> drawable = g.target || still ? nil : [g.layer nextDrawable];
        id<MTLTexture> out = g.target ?: still ?: drawable.texture;
        if (!out) return;
        dispatch_semaphore_wait(g.flight, DISPATCH_TIME_FOREVER);
        g.turn = (g.turn + 1) % FLIGHT;
        size_t need = MAX(n, 1) * sizeof(Inst);
        if (g.buffers[g.turn].length < need) g.buffers[g.turn] = [g.device newBufferWithLength:need * 2 options:MTLResourceStorageModeShared | MTLResourceCPUCacheModeWriteCombined];
        memcpy(g.buffers[g.turn].contents, items, n * sizeof(Inst));
        if (g.mask.width != out.width || g.mask.height != out.height) g.mask = flat_texture(MTLPixelFormatR16Float, out.width, out.height, false, MTLTextureUsageRenderTarget, MTLStorageModeMemoryless);
        MTLRenderPassDescriptor *pass = [MTLRenderPassDescriptor renderPassDescriptor];
        pass.colorAttachments[0].texture = out;
        pass.colorAttachments[0].loadAction = MTLLoadActionClear;
        pass.colorAttachments[0].storeAction = MTLStoreActionStore;
        pass.colorAttachments[0].clearColor = MTLClearColorMake(((clear >> 16) & 255) / 255.0, ((clear >> 8) & 255) / 255.0, (clear & 255) / 255.0, 1.0);
        pass.colorAttachments[1].texture = g.mask;
        pass.colorAttachments[1].loadAction = MTLLoadActionClear;
        pass.colorAttachments[1].storeAction = MTLStoreActionDontCare;
        id<MTLCommandBuffer> cmd = [g.queue commandBuffer];
        os_unfair_lock_lock(&g.lock);
        if (g.raw_len) {
            id<MTLBlitCommandEncoder> blit = [cmd blitCommandEncoder];
            for (uint32_t i = 0; i < g.raw_len; i++) if (g.pictures[g.raw[i]].mipmapLevelCount > 1) [blit generateMipmapsForTexture:g.pictures[g.raw[i]]];
            [blit endEncoding];
            g.raw_len = 0;
        }
        os_unfair_lock_unlock(&g.lock);
        id<MTLRenderCommandEncoder> enc = [cmd renderCommandEncoderWithDescriptor:pass];
        double age = bc_now() - g.cover_at;
        if (age > 0.4) {
            g.was = g.now;
            g.was_soft = g.now_soft;
        }
        View view = { { out.width / g.scale, out.height / g.scale }, g.scale, (float)MIN(1.0, age / 0.4), { g.now.width, g.now.height }, { g.was.width, g.was.height }, { g.films[g.film].width, g.films[g.film].height } };
        [enc setVertexBuffer:g.buffers[g.turn] offset:0 atIndex:0];
        [enc setVertexBytes:&view length:sizeof view atIndex:1];
        [enc setFragmentBytes:&view length:sizeof view atIndex:1];
        [enc setFragmentTexture:g.atlas atIndex:0];
        [enc setFragmentTexture:g.now atIndex:1];
        [enc setFragmentTexture:g.now_soft atIndex:2];
        [enc setFragmentTexture:g.was atIndex:3];
        [enc setFragmentTexture:g.was_soft atIndex:4];
        [enc setFragmentTexture:g.now atIndex:5];
        [enc setFragmentTexture:g.films[g.film] atIndex:6];
        for (size_t i = 0; i < n;) {
            id<MTLRenderPipelineState> pipe = pipe_of(&items[i], view.size[0] * view.size[1]);
            uint32_t shown = shown_in(&items[i]);
            size_t j = i + 1;
            for (; j < n && pipe_of(&items[j], view.size[0] * view.size[1]) == pipe; j++) {
                uint32_t other = shown_in(&items[j]);
                if (other == UINT32_MAX) continue;
                if (shown == UINT32_MAX) shown = other;
                if (other != shown) break;
            }
            id<MTLTexture> picture = picture_of(shown);
            if (picture) [enc setFragmentTexture:picture atIndex:5];
            [enc setRenderPipelineState:pipe];
            [enc drawPrimitives:MTLPrimitiveTypeTriangleStrip vertexStart:0 vertexCount:4 instanceCount:j - i baseInstance:i];
            i = j;
        }
        [enc endEncoding];
        dispatch_semaphore_t flight = g.flight;
        [cmd addCompletedHandler:^(id<MTLCommandBuffer> b) {
            os_unfair_lock_lock(&g.lock);
            g.gpu_sum += (b.GPUEndTime - b.GPUStartTime) * 1e3;
            g.report.frames++;
            os_unfair_lock_unlock(&g.lock);
            dispatch_semaphore_signal(flight);
        }];
        if (drawable) {
            double tap = g.tap, drawn = bc_now();
            g.tap = 0.0;
            [drawable addPresentedHandler:^(id<MTLDrawable> d) {
                if (d.presentedTime <= 0.0) return;
                os_unfair_lock_lock(&g.lock);
                if (tap > 0.0) g.photons[g.report.photons++ % TAPS] = (d.presentedTime - tap) * 1e3;
                g.lead_sum += (d.presentedTime - drawn) * 1e3;
                g.leads++;
                os_unfair_lock_unlock(&g.lock);
            }];
            [cmd presentDrawable:drawable];
        }
        if (still) {
            char *path = g.still;
            g.still = NULL;
            [cmd addCompletedHandler:^(id<MTLCommandBuffer> done) {
                dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                    atomic_store(&g.stilled, write_image(still, path) ? 1 : 2);
                    free(path);
                });
            }];
        }
        [cmd commit];
        if (g.target) [cmd waitUntilCompleted];
    }
}

static CGImageRef open_image(const uint8_t *path, size_t len, int most) {
    NSString *name = [[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding];
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:name], NULL);
    if (!source) return NULL;
    NSDictionary *how = @{ (id)kCGImageSourceCreateThumbnailFromImageAlways : @YES, (id)kCGImageSourceThumbnailMaxPixelSize : @(most), (id)kCGImageSourceCreateThumbnailWithTransform : @YES };
    CGImageRef image = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)how);
    CFRelease(source);
    return image;
}

static id<MTLTexture> upload(CGImageRef image, bool mips, MTLTextureUsage usage) {
    size_t w = MIN(CGImageGetWidth(image), TALLEST), h = MIN(CGImageGetHeight(image), TALLEST);
    uint8_t *bits = calloc(w * h, 4);
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef c = CGBitmapContextCreate(bits, w, h, 8, w * 4, space, kCGImageAlphaPremultipliedFirst | (CGBitmapInfo)kCGBitmapByteOrder32Little);
    CGContextDrawImage(c, CGRectMake(0, 0, w, h), image);
    CGContextRelease(c);
    CGColorSpaceRelease(space);
    id<MTLTexture> t = flat_texture(MTLPixelFormatBGRA8Unorm, w, h, mips, usage, MTLStorageModeShared);
    [t replaceRegion:MTLRegionMake2D(0, 0, w, h) mipmapLevel:0 withBytes:bits bytesPerRow:w * 4];
    free(bits);
    return t;
}

static CGImageRef dusk(void) {
    uint32_t bits[DUSK_W * DUSK_H];
    for (int i = 0; i < DUSK_W * DUSK_H; i++) {
        float k = (float)(i / DUSK_W) / (DUSK_H - 1);
        bits[i] = 0xFF000000 | (uint32_t)(0x3A - 0x28 * k + 0.5f) << 16 | (uint32_t)(0x16 - 0x0F * k + 0.5f) << 8 | (uint32_t)(0x20 - 0x15 * k + 0.5f);
    }
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    CGContextRef ctx = CGBitmapContextCreate(bits, DUSK_W, DUSK_H, 8, DUSK_W * 4, space, kCGImageAlphaNoneSkipFirst | kCGBitmapByteOrder32Little);
    CGImageRef out = CGBitmapContextCreateImage(ctx);
    CGContextRelease(ctx);
    CGColorSpaceRelease(space);
    return out;
}

static bool load_cover(const uint8_t *path, size_t len, id<MTLTexture> __strong *sharp, id<MTLTexture> __strong *soft) {
    CGImageRef image = len ? open_image(path, len, 1920) : NULL, small = len ? open_image(path, len, 1280) : NULL;
    if (!image) image = dusk();
    if (!small) small = dusk();
    bool ok = image && small;
    if (ok) {
        *sharp = upload(image, true, MTLTextureUsageShaderRead);
        id<MTLTexture> raw = upload(small, true, MTLTextureUsageShaderRead);
        *soft = flat_texture(MTLPixelFormatBGRA8Unorm, raw.width, raw.height, true, MTLTextureUsageShaderRead | MTLTextureUsageShaderWrite, MTLStorageModePrivate);
        MPSImageGaussianBlur *blur = [[MPSImageGaussianBlur alloc] initWithDevice:g.device sigma:HAZE];
        blur.edgeMode = MPSImageEdgeModeClamp;
        id<MTLCommandBuffer> cmd = [g.queue commandBuffer];
        id<MTLBlitCommandEncoder> blit = [cmd blitCommandEncoder];
        [blit generateMipmapsForTexture:*sharp];
        [blit generateMipmapsForTexture:raw];
        [blit endEncoding];
        for (NSUInteger i = 0; i < raw.mipmapLevelCount; i++) {
            NSRange level = NSMakeRange(i, 1), slice = NSMakeRange(0, 1);
            [blur encodeToCommandBuffer:cmd sourceTexture:[raw newTextureViewWithPixelFormat:raw.pixelFormat textureType:MTLTextureType2D levels:level slices:slice] destinationTexture:[*soft newTextureViewWithPixelFormat:raw.pixelFormat textureType:MTLTextureType2D levels:level slices:slice]];
        }
        [cmd commit];
        [cmd waitUntilCompleted];
    }
    if (image) CGImageRelease(image);
    if (small) CGImageRelease(small);
    return ok;
}

static void hang_cover(id<MTLTexture> sharp, id<MTLTexture> soft) {
    g.was = g.now;
    g.was_soft = g.now_soft;
    g.now = sharp;
    g.now_soft = soft;
    g.cover_at = g.target ? 0.0 : bc_now();
}

void bc_cover(const uint8_t *path, size_t len) {
    uint32_t want = ++g.cover_want;
    if (g.target) {
        id<MTLTexture> sharp = nil, soft = nil;
        if (load_cover(path, len, &sharp, &soft)) hang_cover(sharp, soft);
        return;
    }
    NSData *name = [NSData dataWithBytes:path length:len];
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        @autoreleasepool {
            id<MTLTexture> sharp = nil, soft = nil;
            bool ok = load_cover(name.bytes, name.length, &sharp, &soft);
            dispatch_async(dispatch_get_main_queue(), ^{ if (ok && want == g.cover_want) hang_cover(sharp, soft); });
        }
    });
}

static char *text_of(const uint8_t *bytes, size_t len) {
    char *text = calloc(len + 1, 1);
    memcpy(text, bytes, len);
    return text;
}

static void read_thumb(Thumb *one, const char *path) {
    @autoreleasepool {
        CGImageRef image = open_image((const uint8_t *)path, strlen(path), THUMB_SIDE);
        id<MTLTexture> skin = nil;
        if (image) {
            skin = upload(image, true, MTLTextureUsageShaderRead);
            CGImageRelease(image);
            id<MTLCommandBuffer> cmd = [g.queue commandBuffer];
            id<MTLBlitCommandEncoder> blit = [cmd blitCommandEncoder];
            [blit generateMipmapsForTexture:skin];
            [blit endEncoding];
            [cmd commit];
            [cmd waitUntilCompleted];
        }
        os_unfair_lock_lock(&t.lock);
        one->skin = (void *)CFBridgingRetain(skin);
        one->at = g.target ? -1.0 : bc_now();
        one->state = skin ? SHOWN : BROKEN;
        os_unfair_lock_unlock(&t.lock);
    }
}

static void read_thumbs(void) {
    os_unfair_lock_lock(&t.lock);
    Thumb *best = NULL;
    for (int i = 0; i < THUMBS; i++) if (t.all[i].state == WANTED && (!best || t.all[i].used > best->used)) best = &t.all[i];
    char *path = best ? strdup(best->path) : NULL;
    if (best) best->state = BUSY;
    os_unfair_lock_unlock(&t.lock);
    if (best) read_thumb(best, path);
    free(path);
}

uint32_t bc_thumb(const uint8_t *path, size_t len, Room *out) {
    os_unfair_lock_lock(&t.lock);
    Thumb *one = NULL, *spare = NULL;
    for (int i = 0; i < THUMBS && !one; i++) {
        Thumb *it = &t.all[i];
        if (it->path && strlen(it->path) == len && !memcmp(it->path, path, len)) one = it;
        else if (it->state != BUSY && (it->state == EMPTY || it->used + 2 < t.frame) && (!spare || it->used < spare->used)) spare = it;
    }
    bool fresh = !one && spare;
    if (fresh) {
        one = spare;
        if (one->skin) CFRelease(one->skin);
        free(one->path);
        *one = (Thumb){ .path = text_of(path, len), .state = g.target ? BUSY : WANTED };
    }
    if (one) one->used = t.frame;
    os_unfair_lock_unlock(&t.lock);
    if (!one) return THUMBS;
    if (fresh && g.target) read_thumb(one, one->path);
    if (fresh && !g.target) {
        if (!t.work) t.work = dispatch_queue_create("thumbs", dispatch_queue_attr_make_with_qos_class(DISPATCH_QUEUE_SERIAL, QOS_CLASS_USER_INITIATED, 0));
        dispatch_async(t.work, ^{ read_thumbs(); });
    }
    os_unfair_lock_lock(&t.lock);
    bool shown = one->state == SHOWN;
    os_unfair_lock_unlock(&t.lock);
    if (!shown) return THUMBS;
    id<MTLTexture> skin = (__bridge id<MTLTexture>)one->skin;
    *out = (Room){ skin.width, skin.height, 1, (float)MIN(10.0, bc_now() - one->at) };
    return (uint32_t)(one - t.all);
}

static bool filled(void) { return (g.window.styleMask & NSWindowStyleMaskFullScreen) != 0; }

uint32_t bc_full(uint32_t on) {
    if (on < 2 && g.window && filled() != (on == 1)) [g.window toggleFullScreen:nil];
    return filled();
}

void bc_zoom(float k) {
    g.small = k;
    [g.view fit];
}

void bc_pick(uint32_t folder) {
    @autoreleasepool {
        NSOpenPanel *panel = [NSOpenPanel openPanel];
        panel.allowsMultipleSelection = !folder;
        panel.canChooseDirectories = folder;
        panel.canChooseFiles = !folder;
        NSMutableArray<UTType *> *kinds = [NSMutableArray array];
        for (NSString *end in @[ @"osz", @"osk", @"osr", @"mp3", @"ogg", @"wav", @"jpg", @"jpeg", @"png" ]) {
            UTType *kind = [UTType typeWithFilenameExtension:end];
            if (kind) [kinds addObject:kind];
        }
        if (!folder) panel.allowedContentTypes = kinds;
        if ([panel runModal] != NSModalResponseOK) return;
        [g.brought addObjectsFromArray:panel.URLs];
        g.flags |= TOUCHED;
    }
}

void bc_visit(const uint8_t *url, size_t len) {
    @autoreleasepool {
        NSString *text = [[NSString alloc] initWithBytes:url length:len encoding:NSUTF8StringEncoding];
        NSURL *page = text ? [NSURL URLWithString:text] : nil;
        if (page) [NSWorkspace.sharedWorkspace openURL:page];
    }
}

void bc_copy(const uint8_t *text, size_t len) {
    @autoreleasepool {
        NSString *copy = [[NSString alloc] initWithBytes:text length:len encoding:NSUTF8StringEncoding];
        if (!copy) return;
        [NSPasteboard.generalPasteboard clearContents];
        [NSPasteboard.generalPasteboard setString:copy forType:NSPasteboardTypeString];
    }
}

static void hang_film(const uint8_t *bits, int w, int h) {
    g.film = (g.film + 1) % FLIGHT;
    id<MTLTexture> t = g.films[g.film];
    if (t.width != (NSUInteger)w || t.height != (NSUInteger)h) t = g.films[g.film] = flat_texture(MTLPixelFormatBGRA8Unorm, w, h, false, MTLTextureUsageShaderRead, MTLStorageModeShared);
    [t replaceRegion:MTLRegionMake2D(0, 0, w, h) mipmapLevel:0 withBytes:bits bytesPerRow:w * 4];
}

void bc_film_open(const uint8_t *path, size_t len) { film_open(text_of(path, len)); }

float bc_film(double at) { return film_at(at, g.target != nil, hang_film); }

uint64_t bc_stable(uint8_t *out, size_t len) {
    (void)out;
    (void)len;
    return 0;
}

uint64_t bc_dropped(uint8_t *out, size_t len) {
    if (!g.brought.count) return 0;
    const char *path = g.brought[0].fileSystemRepresentation;
    size_t n = strlen(path);
    if (n <= len) memcpy(out, path, n);
    [g.brought removeObjectAtIndex:0];
    return n <= len ? n : 0;
}

static id<MTLTexture> read_picture(const uint8_t *path, size_t len, uint32_t most, Room *out) {
    @autoreleasepool {
        NSString *name = [[NSString alloc] initWithBytes:path length:len encoding:NSUTF8StringEncoding];
        CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)[NSURL fileURLWithPath:name], NULL);
        CGImageRef image = source ? CGImageSourceCreateImageAtIndex(source, 0, NULL) : NULL;
        if (source) CFRelease(source);
        if (!image) return nil;
        *out = (Room){ CGImageGetWidth(image), CGImageGetHeight(image), 1, 0 };
        if (MAX(out->w, out->h) > most) {
            CGImageRelease(image);
            image = open_image(path, len, (int)most);
            if (!image) return nil;
        }
        id<MTLTexture> skin = upload(image, CGImageGetWidth(image) > 1 && CGImageGetHeight(image) > 1, MTLTextureUsageShaderRead);
        CGImageRelease(image);
        return skin;
    }
}

static void hang_picture(uint32_t i, uint32_t turn, id<MTLTexture> skin, Room size) {
    os_unfair_lock_lock(&g.lock);
    if (turn == g.pictures_turn) {
        g.pictures[i] = skin;
        g.sizes[i] = size;
        g.hung[i] = skin ? HUNG : TORN;
        g.raw[g.raw_len++] = i;
    }
    os_unfair_lock_unlock(&g.lock);
}

uint32_t bc_picture_later(const uint8_t *path, size_t len, uint32_t most) {
    if (g.pictures_len == PICTURES) return PICTURES;
    uint32_t i = g.pictures_len++, turn = g.pictures_turn;
    g.hung[i] = HANGS;
    if (g.target) {
        Room size = { 0 };
        id<MTLTexture> skin = read_picture(path, len, most, &size);
        hang_picture(i, turn, skin, size);
        return i;
    }
    if (!g.readers) {
        g.readers = [NSOperationQueue new];
        g.readers.maxConcurrentOperationCount = READERS;
        g.readers.qualityOfService = NSQualityOfServiceUserInitiated;
    }
    NSData *name = [NSData dataWithBytes:path length:len];
    [g.readers addOperationWithBlock:^{
        Room size = { 0 };
        id<MTLTexture> skin = read_picture(name.bytes, name.length, most, &size);
        hang_picture(i, turn, skin, size);
    }];
    return i;
}

uint32_t bc_picture_ready(uint32_t i, Room *out) {
    os_unfair_lock_lock(&g.lock);
    uint32_t hung = g.hung[i];
    *out = g.sizes[i];
    os_unfair_lock_unlock(&g.lock);
    return hung;
}

uint32_t bc_picture_wait(uint32_t i, Room *out) {
    uint32_t hung;
    while ((hung = bc_picture_ready(i, out)) == HANGS) usleep(100);
    return hung;
}

void bc_pictures_cut(uint32_t from) {
    [g.readers cancelAllOperations];
    os_unfair_lock_lock(&g.lock);
    for (uint32_t i = from; i < g.pictures_len; i++) g.pictures[i] = nil;
    g.pictures_len = MIN(from, g.pictures_len);
    g.pictures_turn++;
    uint32_t kept = 0;
    for (uint32_t i = 0; i < g.raw_len; i++) if (g.raw[i] < from) g.raw[kept++] = g.raw[i];
    g.raw_len = kept;
    os_unfair_lock_unlock(&g.lock);
}

void bc_pictures_clear(void) { bc_pictures_cut(0); }

uint32_t bc_pictures_count(void) { return g.pictures_len; }

static CTFontRef font_of(uint32_t weight, double px) {
    static CFMutableDictionaryRef fonts;
    if (!fonts) fonts = CFDictionaryCreateMutable(NULL, 0, NULL, &kCFTypeDictionaryValueCallBacks);
    const void *key = (const void *)(uintptr_t)(((uint64_t)(px * 4.0) << 8) | weight | 0x80);
    CTFontRef kept = CFDictionaryGetValue(fonts, key);
    if (kept) return kept;
    static CTFontDescriptorRef own[4];
    const void *files[] = { REGULAR, SEMIBOLD, HEAVY, ICONS };
    const size_t sizes[] = { sizeof REGULAR, sizeof SEMIBOLD, sizeof HEAVY, sizeof ICONS };
    uint32_t i = MIN(weight, 3);
    if (!own[i]) own[i] = CTFontManagerCreateFontDescriptorFromData((__bridge CFDataRef)[NSData dataWithBytesNoCopy:(void *)files[i] length:sizes[i] freeWhenDone:NO]);
    CTFontRef made = CTFontCreateWithFontDescriptor(own[i], px, NULL);
    CFDictionarySetValue(fonts, key, made);
    CFRelease(made);
    return made;
}

static Slot carve_glyph(uint32_t code, uint32_t weight, float px) {
    CTFontRef base = CFRetain(font_of(weight, px));
    UniChar pair[2];
    CFIndex units = CFStringGetSurrogatePairForLongCharacter(code, pair) ? 2 : 1;
    if (units == 1) pair[0] = (UniChar)code;
    CGGlyph glyph[2] = { 0 };
    if (!CTFontGetGlyphsForCharacters(base, pair, glyph, units)) {
        CFStringRef text = CFStringCreateWithCharacters(NULL, pair, units);
        CTFontRef other = CTFontCreateForString(base, text, CFRangeMake(0, units));
        CFRelease(text);
        CFRelease(base);
        base = other;
        CTFontGetGlyphsForCharacters(base, pair, glyph, units);
    }
    CGSize step;
    CTFontGetAdvancesForGlyphs(base, kCTFontOrientationDefault, glyph, &step, 1);
    CGRect r = CTFontGetBoundingRectsForGlyphs(base, kCTFontOrientationDefault, glyph, NULL, 1);
    Slot out = { .step = (float)step.width / g.scale };
    int left = (int)floor(r.origin.x) - 1, bottom = (int)floor(r.origin.y) - 1;
    uint32_t w = (uint32_t)((int)ceil(CGRectGetMaxX(r)) + 1 - left), h = (uint32_t)((int)ceil(CGRectGetMaxY(r)) + 1 - bottom);
    if (r.size.width > 0.0 && w < ATLAS / 2 && h < ATLAS / 2) {
        if (g.pen_x + w + 1 > ATLAS) {
            g.pen_x = 1;
            g.pen_y += g.shelf + 1;
            g.shelf = 0;
        }
        if (g.pen_y + h + 1 > ATLAS) clear_atlas();
        uint8_t *bits = calloc(w, h);
        CGContextRef c = CGBitmapContextCreate(bits, w, h, 8, w, NULL, (CGBitmapInfo)kCGImageAlphaOnly);
        CGPoint at = CGPointMake(-left, -bottom);
        CTFontDrawGlyphs(base, glyph, &at, 1, c);
        CGContextRelease(c);
        [g.atlas replaceRegion:MTLRegionMake2D(g.pen_x, g.pen_y, w, h) mipmapLevel:0 withBytes:bits bytesPerRow:w];
        free(bits);
        out = (Slot){ (float)g.pen_x, (float)g.pen_y, (float)w, (float)h, left / g.scale, -(bottom + (int)h) / g.scale, out.step, 0 };
        g.pen_x += w + 1;
        g.shelf = MAX(g.shelf, h);
    }
    CFRelease(base);
    return out;
}

void bc_glyph(uint32_t code, uint32_t weight, float size, Slot *out) {
    float px = roundf(size * g.scale * 2.0f) / 2.0f;
    uint64_t key = ((uint64_t)code << 24) | ((uint64_t)(px * 2.0f) << 4) | (weight << 1) | 1;
    if (g.kept_len > SLOTS / 2) clear_atlas();
    uint64_t at = (key * 0x9E3779B97F4A7C15ull) >> 51;
    while (g.kept[at].key && g.kept[at].key != key) at = (at + 1) % SLOTS;
    if (!g.kept[at].key) {
        @autoreleasepool {
            Slot slot = carve_glyph(code, weight, px);
            at = (key * 0x9E3779B97F4A7C15ull) >> 51;
            while (g.kept[at].key) at = (at + 1) % SLOTS;
            g.kept[at] = (Kept){ key, slot };
            g.kept_len++;
        }
    }
    *out = g.kept[at].slot;
}

uint32_t bc_png(const uint8_t *path, size_t len) {
    char *name = text_of(path, len);
    bool ok = write_image(g.target, name);
    free(name);
    return ok;
}

void bc_yield(void) {}

void bc_shoot(const uint8_t *path, size_t len) {
    free(g.still);
    g.still = text_of(path, len);
}

uint32_t bc_shot(void) { return atomic_exchange(&g.stilled, 0); }

static void mark(double host, bool rolling) {
    atomic_fetch_add_explicit(&a.seq, 1, memory_order_acq_rel);
    a.mark_host = host;
    a.mark_ms = a.song;
    a.mark_speed = a.now;
    a.mark_rolling = rolling;
    atomic_fetch_add_explicit(&a.seq, 1, memory_order_acq_rel);
}

static void sieve(Sieve *s, float goal, float rest, float *out, uint32_t n) {
    if (goal == rest && fabsf(s->cut - rest) < 1.0f) {
        *s = (Sieve){ .cut = rest };
        return;
    }
    double g = 0.0, k = 1.4, a1 = 1.0;
    for (uint32_t i = 0; i < n; i++) {
        if (i % 16 == 0) {
            s->cut += (goal - s->cut) * 0.05f;
            g = tan(3.141592653589793 * MIN(s->cut, a.rate * 0.49) / a.rate);
            a1 = 1.0 / (1.0 + g * (g + k));
        }
        for (int c = 0; c < 2; c++) {
            double *z = s->z[c], x = out[i * 2 + c], left = x - z[1];
            double band = a1 * (z[0] + g * left), deep = z[1] + g * band;
            z[0] = 2.0 * band - z[0];
            z[1] = 2.0 * deep - z[1];
            out[i * 2 + c] = (float)(rest > 0.0f ? deep : x - k * band - deep);
        }
    }
}

static void sink(float *out, UInt32 n) {
    uint64_t read = atomic_load_explicit(&a.read, memory_order_relaxed), have = atomic_load_explicit(&a.wrote, memory_order_acquire) - read;
    float loud = atomic_load_explicit(&a.music, memory_order_relaxed);
    double ran = 0.0;
    for (UInt32 i = 0; i < n && a.afloat > 0.0; i++) {
        a.afloat = MAX(0.0, a.afloat - 1.0 / (a.sinks * a.rate));
        a.part += a.afloat;
        uint64_t j = (uint64_t)a.part;
        if (a.pos < 0 || j + 1 >= have) continue;
        const float *s = a.tape + ((read + j) % TAPE) * 2, *t = a.tape + ((read + j + 1) % TAPE) * 2;
        float k = (float)(a.part - j), v = loud * (float)MIN(1.0, a.afloat * 1.6);
        out[i * 2] = (s[0] + (t[0] - s[0]) * k) * v;
        out[i * 2 + 1] = (s[1] + (t[1] - s[1]) * k) * v;
        ran += a.pace[(read + j) % TAPE] * a.afloat;
    }
    uint64_t whole = MIN((uint64_t)a.part, have);
    a.part -= whole;
    if (a.pos >= 0) atomic_store_explicit(&a.read, read + whole, memory_order_release);
    a.song += ran / a.rate * 1e3;
    if (a.afloat <= 0.0) a.rolling = false;
}

static void sound(float *out, UInt32 n, double host) {
    uint32_t tail = atomic_load_explicit(&a.shot_tail, memory_order_relaxed), head = atomic_load_explicit(&a.shot_head, memory_order_acquire);
    for (; tail != head; tail++) {
        Shot s = a.shots[tail % QUEUE];
        Voice *free_voice = &a.voices[0];
        for (int i = 0; i < VOICES; i++) {
            if (a.voices[i].at >= a.voices[i].len) {
                free_voice = &a.voices[i];
                break;
            }
            if (a.voices[i].at > free_voice->at) free_voice = &a.voices[i];
        }
        *free_voice = (Voice){ a.samples[s.id], a.lengths[s.id], 0, s.gain * MIN(1.0f, 1.0f - s.pan), s.gain * MIN(1.0f, 1.0f + s.pan), s.scene, s.rate };
        if (s.at > 0.0) {
            atomic_fetch_add_explicit(&a.heard_us, (uint64_t)MAX(0.0, (host + a.latency - s.at) * 1e6), memory_order_relaxed);
            atomic_fetch_add_explicit(&a.heard, 1, memory_order_relaxed);
        }
    }
    atomic_store_explicit(&a.shot_tail, tail, memory_order_release);
    uint32_t scene = atomic_load_explicit(&a.scene, memory_order_relaxed);
    for (int i = 0; i < VOICES; i++) {
        Voice *v = &a.voices[i];
        float keep = v->scene && v->scene != scene ? 0.99f : 1.0f;
        for (UInt32 k = 0; k < n && v->at < v->len; k++, v->at += v->rate) {
            uint32_t j = (uint32_t)v->at, next = MIN(j + 1, v->len - 1);
            float part = (float)(v->at - j);
            out[k * 2] += (v->data[j * 2] + (v->data[next * 2] - v->data[j * 2]) * part) * v->left;
            out[k * 2 + 1] += (v->data[j * 2 + 1] + (v->data[next * 2 + 1] - v->data[j * 2 + 1]) * part) * v->right;
            v->left *= keep;
            v->right *= keep;
        }
        if (keep < 1.0f && v->left < 0.001f) v->at = v->len;
    }
    for (int i = 0; i < LOOPS; i++) {
        Loop *l = &a.loops[i];
        uint32_t id = atomic_load_explicit(&l->id, memory_order_acquire);
        float goal = id == l->now ? atomic_load_explicit(&l->gain, memory_order_relaxed) : 0.0f, pan = atomic_load_explicit(&l->pan, memory_order_relaxed);
        if (l->level <= 0.0001f && id != l->now) {
            l->now = id;
            l->at = 0;
        }
        if (a.lengths[l->now] == 0 || (l->level <= 0.0001f && goal <= 0.0f)) continue;
        for (UInt32 k = 0; k < n; k++) {
            l->level += (goal - l->level) * 0.004f;
            const float *s = a.samples[l->now] + l->at * 2;
            out[k * 2] += s[0] * l->level * MIN(1.0f, 1.0f - pan);
            out[k * 2 + 1] += s[1] * l->level * MIN(1.0f, 1.0f + pan);
            l->at = (l->at + 1) % a.lengths[l->now];
        }
    }
}

static OSStatus render(void *ctx, AudioUnitRenderActionFlags *flags, const AudioTimeStamp *ts, UInt32 bus, UInt32 n, AudioBufferList *io) {
    float *out = io->mBuffers[0].mData;
    memset(out, 0, n * 8);
    double host = AudioConvertHostTimeToNanos(ts->mHostTime) * 1e-9;
    if (os_unfair_lock_trylock(&a.lock)) {
        bool ready = atomic_load_explicit(&a.ready, memory_order_acquire), rolling = a.rolling && ready;
        if (ready) {
            uint64_t next = atomic_load_explicit(&a.read, memory_order_relaxed);
            if (a.pos >= 0) a.now = atomic_load_explicit(&a.wrote, memory_order_acquire) > next ? a.pace[next % TAPE] : a.last;
            if (a.sinks > 0.0) a.now *= a.afloat;
            mark(host, rolling);
        }
        if (rolling && a.sinks > 0.0) sink(out, n);
        else if (rolling) {
            UInt32 k = a.pos < 0 ? (UInt32)MIN((int64_t)n, -a.pos) : 0;
            uint64_t read = atomic_load_explicit(&a.read, memory_order_relaxed);
            uint64_t have = atomic_load_explicit(&a.wrote, memory_order_acquire) - read;
            UInt32 m = (UInt32)MIN((uint64_t)(n - k), have);
            float want = atomic_load_explicit(&a.music, memory_order_relaxed), step = (want - a.music_now) / n;
            double ran = k * a.now;
            for (UInt32 i = 0; i < m; i++) {
                const float *s = a.tape + ((read + i) % TAPE) * 2;
                ran += a.pace[(read + i) % TAPE];
                float v = a.music_now + step * (k + i);
                out[(k + i) * 2] = s[0] * v;
                out[(k + i) * 2 + 1] = s[1] * v;
            }
            a.music_now = want;
            atomic_store_explicit(&a.read, read + m, memory_order_release);
            bool ended = atomic_load_explicit(&a.ended, memory_order_acquire);
            if (k + m < n && !ended) atomic_fetch_add_explicit(&a.stalls, 1, memory_order_relaxed);
            if (m) a.last = a.pace[(read + m - 1) % TAPE];
            if (ended) ran += (n - k - m) * a.last;
            a.pos += ended ? n : k + m;
            a.song += ran / a.rate * 1e3;
        }
        os_unfair_lock_unlock(&a.lock);
    }
    sieve(&a.low, atomic_load_explicit(&a.veil_low, memory_order_relaxed), 22049.0f, out, n);
    sieve(&a.high, atomic_load_explicit(&a.veil_high, memory_order_relaxed), 0.0f, out, n);
    if (os_unfair_lock_trylock(&a.shelf)) {
        sound(out, n, host);
        os_unfair_lock_unlock(&a.shelf);
    }
    float goal = atomic_load_explicit(&a.master, memory_order_relaxed), haste = atomic_load_explicit(&a.haste, memory_order_relaxed);
    for (UInt32 i = 0; i < n * 2; i++) {
        if (i % 2 == 0) a.mastered += (goal - a.mastered) * haste;
        out[i] = fmaxf(-1.0f, fminf(1.0f, out[i] * a.mastered));
    }
    return noErr;
}

static UInt32 device_number(AudioDeviceID device, AudioObjectPropertySelector what, AudioObjectPropertyScope scope) {
    AudioObjectPropertyAddress at = { what, scope, kAudioObjectPropertyElementMain };
    UInt32 v = 0, size = sizeof v;
    return AudioObjectGetPropertyData(device, &at, 0, NULL, &size, &v) == noErr ? v : 0;
}

static void measure_device(void) {
    AudioDeviceID device = 0;
    UInt32 size = sizeof device;
    AudioUnitGetProperty(a.unit, kAudioOutputUnitProperty_CurrentDevice, kAudioUnitScope_Global, 0, &device, &size);
    Float64 rate = 48000.0;
    size = sizeof rate;
    AudioObjectPropertyAddress at = { kAudioDevicePropertyNominalSampleRate, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain };
    AudioObjectGetPropertyData(device, &at, 0, NULL, &size, &rate);
    UInt32 frames = 128;
    AudioObjectPropertyAddress buffer = { kAudioDevicePropertyBufferFrameSize, kAudioObjectPropertyScopeGlobal, kAudioObjectPropertyElementMain };
    AudioObjectSetPropertyData(device, &buffer, 0, NULL, sizeof frames, &frames);
    AudioStreamID stream = 0;
    size = sizeof stream;
    AudioObjectPropertyAddress streams = { kAudioDevicePropertyStreams, kAudioObjectPropertyScopeOutput, kAudioObjectPropertyElementMain };
    AudioObjectGetPropertyData(device, &streams, 0, NULL, &size, &stream);
    UInt32 late = device_number(device, kAudioDevicePropertyLatency, kAudioObjectPropertyScopeOutput) + (stream ? device_number(stream, kAudioStreamPropertyLatency, kAudioObjectPropertyScopeGlobal) : 0);
    a.latency = late / rate;
    if (a.rate == 0.0) a.rate = rate;
}

uint32_t bc_audio_open(void) {
    atomic_store(&a.haste, 1.0f);
    atomic_store(&a.master, 1.0f);
    a.mastered = 1.0f;
    AudioComponentDescription want = { kAudioUnitType_Output, kAudioUnitSubType_DefaultOutput, kAudioUnitManufacturer_Apple, 0, 0 };
    AudioComponent found = AudioComponentFindNext(NULL, &want);
    if (!found || AudioComponentInstanceNew(found, &a.unit)) return 0;
    measure_device();
    a.tape = calloc(TAPE, 8);
    a.pace = calloc(TAPE, 8);
    AudioStreamBasicDescription f = { a.rate, kAudioFormatLinearPCM, kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, 8, 1, 8, 2, 32, 0 };
    AURenderCallbackStruct call = { render, NULL };
    if (AudioUnitSetProperty(a.unit, kAudioUnitProperty_StreamFormat, kAudioUnitScope_Input, 0, &f, sizeof f)) return 0;
    if (AudioUnitSetProperty(a.unit, kAudioUnitProperty_SetRenderCallback, kAudioUnitScope_Input, 0, &call, sizeof call)) return 0;
    a.alive = AudioUnitInitialize(a.unit) == noErr && AudioOutputUnitStart(a.unit) == noErr;
    return a.alive;
}

double bc_audio_rate(void) { return a.rate; }

void bc_audio_close(void) {
    atomic_store(&a.stop, true);
    if (a.working) pthread_join(a.worker, NULL);
    a.working = false;
    if (a.unit) AudioOutputUnitStop(a.unit);
}

typedef struct { short *data; SInt64 size; } Plain;

static OSStatus read_plain(void *ctx, SInt64 at, UInt32 want, void *to, UInt32 *got) {
    Plain *p = ctx;
    *got = (UInt32)MAX(0, MIN((SInt64)want, p->size - at));
    memcpy(to, (char *)p->data + at, *got);
    return noErr;
}

static SInt64 plain_size(void *ctx) { return ((Plain *)ctx)->size; }

static AudioFileID open_vorbis(const char *path, Plain *p) {
    int channels = 0, rate = 0;
    short *data = NULL;
    int frames = stb_vorbis_decode_filename(path, &channels, &rate, &data);
    if (frames <= 0) return NULL;
    uint32_t bytes = (uint32_t)frames * (uint32_t)channels * 2, half = (uint32_t)channels * 2;
    uint32_t head[] = { 'FFIR', bytes + 36, 'EVAW', ' tmf', 16, 1 | (uint32_t)channels << 16, (uint32_t)rate, (uint32_t)rate * half, half | 16 << 16, 'atad', bytes };
    p->size = bytes + sizeof head;
    p->data = malloc((size_t)p->size);
    memcpy(p->data, head, sizeof head);
    memcpy((char *)p->data + sizeof head, data, bytes);
    free(data);
    AudioFileID id = NULL;
    AudioFileOpenWithCallbacks(p, read_plain, NULL, plain_size, NULL, kAudioFileWAVEType, &id);
    return id;
}

static bool starts_with_ogg(const char *path) {
    char head[4] = { 0 };
    FILE *file = fopen(path, "rb");
    if (!file) return false;
    bool ogg = fread(head, 1, 4, file) == 4 && memcmp(head, "OggS", 4) == 0;
    fclose(file);
    return ogg;
}

static bool only_itunes(const char *path) {
    @autoreleasepool {
        NSData *file = [NSData dataWithContentsOfFile:@(path) options:NSDataReadingMappedIfSafe error:nil];
        const uint8_t *b = file.bytes;
        if (file.length < 10 || memcmp(b, "ID3", 3)) return false;
        size_t tag = MIN(file.length, 10 + ((size_t)b[6] << 21 | b[7] << 14 | b[8] << 7 | b[9])), frame = MIN(file.length - tag, 256);
        return memmem(b, tag, "iTunSMPB", 8) && !memmem(b + tag, frame, "Info", 4) && !memmem(b + tag, frame, "Xing", 4);
    }
}

static void close_song(ExtAudioFileRef file, Plain *p) {
    if (file) ExtAudioFileDispose(file);
    free(p->data);
    p->data = NULL;
}

static ExtAudioFileRef open_song(const char *path, double rate, double *pad, Plain *p) {
    if (!*path) return NULL;
    CFURLRef url = CFURLCreateFromFileSystemRepresentation(NULL, (const UInt8 *)path, (CFIndex)strlen(path), false);
    AudioFileID id = starts_with_ogg(path) ? open_vorbis(path, p) : NULL;
    AudioFileTypeID hints[] = { 0, kAudioFileMP3Type };
    for (int i = 0; i < 2 && !id; i++) AudioFileOpenURL(url, kAudioFileReadPermission, hints[i], &id);
    CFRelease(url);
    ExtAudioFileRef file = NULL;
    if (!id || ExtAudioFileWrapAudioFileID(id, false, &file)) return NULL;
    AudioStreamBasicDescription in = { 0 }, out = { rate, kAudioFormatLinearPCM, kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked, 8, 1, 8, 2, 32, 0 };
    UInt32 size = sizeof in;
    ExtAudioFileGetProperty(file, kExtAudioFileProperty_FileDataFormat, &size, &in);
    AudioFilePacketTableInfo table = { 0 };
    size = sizeof table;
    AudioFileGetProperty(id, kAudioFilePropertyPacketTableInfo, &size, &table);
    bool cut = in.mFormatID == kAudioFormatMPEGLayer3 && in.mSampleRate > 0.0 && (table.mPrimingFrames == 0 || only_itunes(path));
    *pad = cut ? (529.0 + table.mPrimingFrames) / in.mSampleRate : 0.0;
    if (ExtAudioFileSetProperty(file, kExtAudioFileProperty_ClientDataFormat, sizeof out, &out)) {
        ExtAudioFileDispose(file);
        return NULL;
    }
    return file;
}

static bool spill(const float *from, size_t n, uint64_t *wrote, double speed) {
    while (n > 0) {
        size_t held = *wrote - atomic_load_explicit(&a.read, memory_order_acquire), room = TAPE - held;
        if (atomic_load(&a.stop)) return false;
        if (a.live ? held > (size_t)(a.rate * 0.06) : room < CHUNK) {
            usleep(5000);
            continue;
        }
        size_t m = MIN(n, room);
        for (size_t i = 0; i < m; i++) {
            memcpy(a.tape + ((*wrote + i) % TAPE) * 2, from + i * 2, 8);
            a.pace[(*wrote + i) % TAPE] = speed;
        }
        from += m * 2;
        n -= m;
        *wrote += m;
        atomic_store_explicit(&a.wrote, *wrote, memory_order_release);
        atomic_store_explicit(&a.ready, true, memory_order_release);
    }
    return true;
}

static void stretch_open(Stretch *t, int64_t start) {
    t->lap = (int64_t)(a.rate * 0.008);
    t->hop = (int64_t)(a.rate * 0.034);
    t->seek = (int64_t)(a.rate * 0.007);
    t->spare = a.live ? t->hop * 2 : 0;
    t->song = start * a.tempo;
    t->base = (int64_t)floor(t->song + t->hop * 0.7 * (a.tempo - 1.0)) - t->seek - 1 - t->spare;
    t->room = (size_t)(a.rate * 0.5) + CHUNK;
    t->in = calloc(t->room, 8);
    t->jolt = calloc(t->room, 4);
    t->tail = calloc((size_t)t->lap, 8);
}

static void feel_jolts(Stretch *t) {
    float quick = 1.0f / (float)(a.rate * 0.001), lazy = 1.0f / (float)(a.rate * 0.012);
    for (; t->felt < t->have; t->felt++) {
        float l = t->in[t->felt * 2] + t->in[t->felt * 2 + 1], power = l * l;
        t->fast += (power - t->fast) * quick;
        t->slow += (power - t->slow) * lazy;
        t->jolt[t->felt] = (float)(t->fast / (t->slow + 1e-5));
    }
}

static int64_t calm_hop(const Stretch *t, int64_t at, double speed) {
    double best = INFINITY;
    int64_t found = t->hop, step = (int64_t)(a.rate * 0.002);
    for (int64_t hop = t->hop - step * 8; hop <= t->hop + step * 8; hop += step) {
        int64_t here = at + hop, there = (int64_t)llround(t->song + hop * speed + t->hop * 0.7 * (speed - 1.0)) - t->base;
        int64_t lo = MIN(here, there) - t->seek / 2, hi = MAX(here, there) + t->lap + t->seek / 2;
        float worst = 0.0f;
        for (int64_t i = MAX(0, lo); i < hi; i += 8) worst = MAX(worst, t->jolt[i]);
        double cost = worst + 0.3 * fabs((double)(hop - t->hop)) / t->hop;
        if (cost < best) {
            best = cost;
            found = hop;
        }
    }
    return found;
}

static int64_t best_fit(const Stretch *t, int64_t near) {
    double best = -INFINITY;
    int64_t found = near;
    for (int64_t at = near - t->seek; at <= near + t->seek; at++) {
        const float *x = t->in + at * 2;
        double like = 0.0, power = 1e-9;
        for (int64_t i = 0; i < t->lap; i += 2) {
            float l = x[i * 2] + x[i * 2 + 1];
            like += l * (t->tail[i * 2] + t->tail[i * 2 + 1]);
            power += l * l;
        }
        double fit = like / sqrt(power);
        if (fit > best) {
            best = fit;
            found = at;
        }
    }
    return found;
}

static bool stretch(Stretch *t, const float *more, size_t n, uint64_t *wrote) {
    memcpy(t->in + t->have * 2, more, n * 8);
    t->have += n;
    feel_jolts(t);
    float out[8192 * 2];
    for (;;) {
        double speed = a.live ? atomic_load(&a.want) : a.tempo;
        int64_t near = (int64_t)llround(t->song + t->hop * 0.7 * (speed - 1.0)) - t->base;
        int64_t ahead = (int64_t)((t->hop * 2) * MAX(1.0, speed)) + t->lap + t->seek * 2;
        if (near + ahead > (int64_t)t->have) {
            int64_t spent = MIN((int64_t)t->have, near - t->seek - 1 - t->spare);
            if (spent > 0) {
                memmove(t->in, t->in + spent * 2, (t->have - (size_t)spent) * 8);
                memmove(t->jolt, t->jolt + spent, (t->have - (size_t)spent) * 4);
                t->have -= (size_t)spent;
                t->felt -= (size_t)spent;
                t->base += spent;
            }
            return true;
        }
        int64_t at = t->warm ? best_fit(t, near) : near, hop = calm_hop(t, at, speed);
        const float *x = t->in + at * 2;
        memcpy(out, x, (size_t)hop * 8);
        for (int64_t i = 0; t->warm && i < t->lap * 2; i++) {
            float k = (float)(i / 2) / t->lap;
            out[i] = t->tail[i] * (1.0f - k) + x[i] * k;
        }
        memcpy(t->tail, x + hop * 2, (size_t)t->lap * 8);
        t->warm = true;
        t->song += hop * speed;
        if (!spill(out, (size_t)hop, wrote, speed * a.pitch)) return false;
    }
}

static float between(const float *x, float t) {
    float a = x[-2], b = x[0], c = x[2], d = x[4];
    return b + 0.5f * t * (c - a + t * (2.0f * a - 5.0f * b + 4.0f * c - d + t * (3.0f * (b - c) + d - a)));
}

static bool glide(Glide *v, const float *more, size_t n, uint64_t *wrote) {
    memcpy(v->in + v->have * 2, more, n * 8);
    v->have += n;
    for (;;) {
        float out[SLICE * 2];
        double speed = atomic_load(&a.want);
        size_t m = 0;
        for (; m < SLICE && (size_t)v->at + 2 < v->have; m++, v->at += speed) {
            const float *x = v->in + (size_t)v->at * 2;
            float part = (float)(v->at - floor(v->at));
            out[m * 2] = between(x, part);
            out[m * 2 + 1] = between(x + 1, part);
        }
        if (m == 0) break;
        if (!spill(out, m, wrote, speed)) return false;
    }
    size_t spent = MIN(v->have, (size_t)v->at - 1);
    memmove(v->in, v->in + spent * 2, (v->have - spent) * 8);
    v->have -= spent;
    v->at -= spent;
    return true;
}

static void *decode(void *ctx) {
    pthread_set_qos_class_self_np(QOS_CLASS_USER_INITIATED, 0);
    double pad = 0.0;
    bool slides = a.live && a.bends, bend = a.live ? !a.bends : a.tempo != 1.0;
    double read = slides ? 1.0 : a.pitch, speed = a.pitch * a.tempo;
    Plain plain = { 0 };
    ExtAudioFileRef file = open_song(a.path, a.rate / read, &pad, &plain);
    int64_t start = (int64_t)llround((a.from * 1e-3 - pad) * a.rate / speed);
    os_unfair_lock_lock(&a.lock);
    a.pos = start;
    a.song = (start / a.rate * speed + pad) * 1e3;
    os_unfair_lock_unlock(&a.lock);
    Stretch t = { 0 };
    Glide v = { .have = 1, .at = 1.0 };
    int64_t drop = MAX(0, start);
    if (slides) drop = (int64_t)llround(drop * speed);
    if (bend) {
        stretch_open(&t, drop);
        drop = t.base;
        t.have = t.felt = (size_t)MAX(0, -drop);
    }
    float chunk[CHUNK * 2];
    uint64_t wrote = 0;
    bool more = file != NULL;
    while (more && !atomic_load(&a.stop)) {
        UInt32 n = CHUNK;
        AudioBufferList list = { 1, { { 2, sizeof chunk, chunk } } };
        if (ExtAudioFileRead(file, &n, &list) || n == 0) break;
        UInt32 skip = (UInt32)MIN((int64_t)n, MAX(0, drop));
        drop -= skip;
        more = slides ? glide(&v, chunk + skip * 2, n - skip, &wrote) : bend ? stretch(&t, chunk + skip * 2, n - skip, &wrote) : spill(chunk + skip * 2, n - skip, &wrote, speed);
    }
    memset(chunk, 0, sizeof chunk);
    for (int i = 0; bend && more && i < 2; i++) more = stretch(&t, chunk, CHUNK, &wrote);
    free(t.in);
    free(t.jolt);
    free(t.tail);
    close_song(file, &plain);
    if (!atomic_load(&a.stop)) {
        atomic_store(&a.ended, true);
        atomic_store(&a.ready, true);
    }
    return NULL;
}

void bc_song_start(const uint8_t *path, size_t len, double from, double pitch, double tempo, uint32_t live) {
    atomic_fetch_add(&a.scene, 1);
    if (!a.alive) {
        a.mark_speed = pitch * tempo;
        a.mark_host = bc_now();
        a.mark_ms = from;
        a.mark_rolling = true;
        return;
    }
    atomic_store(&a.stop, true);
    if (a.working) pthread_join(a.worker, NULL);
    measure_device();
    os_unfair_lock_lock(&a.lock);
    a.ready = false;
    a.rolling = true;
    a.sinks = 0.0;
    a.wrote = 0;
    a.read = 0;
    a.ended = false;
    a.from = from;
    a.pitch = pitch;
    a.tempo = tempo;
    a.live = live != 0;
    a.bends = live == 2;
    a.now = a.last = pitch * tempo;
    a.want = live == 1 ? tempo : pitch * tempo;
    a.song = from;
    a.music_now = 0.0f;
    a.pos = (int64_t)llround(from * 1e-3 * a.rate / a.now);
    mark(bc_now(), false);
    os_unfair_lock_unlock(&a.lock);
    free(a.path);
    a.path = calloc(len + 1, 1);
    memcpy(a.path, path, len);
    atomic_store(&a.stop, false);
    a.working = pthread_create(&a.worker, NULL, decode, NULL) == 0;
}

double bc_song_at(double host) {
    double from, ms, speed;
    bool rolling;
    uint32_t seq;
    do {
        seq = atomic_load_explicit(&a.seq, memory_order_acquire);
        from = a.mark_host;
        ms = a.mark_ms;
        speed = a.mark_speed;
        rolling = a.mark_rolling;
        atomic_thread_fence(memory_order_acquire);
    } while ((seq & 1) || seq != atomic_load_explicit(&a.seq, memory_order_acquire));
    return rolling ? ms + (host - from - a.latency) * 1e3 * speed : ms;
}

void bc_song_tempo(double speed) {
    atomic_store(&a.want, speed);
    if (a.alive) return;
    double now = bc_now();
    a.mark_ms = bc_song_at(now);
    a.mark_host = now;
    a.mark_speed = speed;
}

void bc_song_roll(uint32_t on) {
    if (!on) atomic_fetch_add(&a.scene, 1);
    if (!a.alive) {
        double now = bc_now();
        a.mark_ms = bc_song_at(now);
        a.mark_host = now;
        a.mark_rolling = on != 0;
        return;
    }
    os_unfair_lock_lock(&a.lock);
    a.rolling = on != 0;
    a.sinks = 0.0;
    os_unfair_lock_unlock(&a.lock);
}

void bc_song_sink(double seconds) {
    if (!a.alive) {
        bc_song_roll(0);
        return;
    }
    os_unfair_lock_lock(&a.lock);
    a.sinks = seconds;
    a.afloat = 1.0;
    a.part = 0.0;
    os_unfair_lock_unlock(&a.lock);
}

uint32_t bc_song_over(void) { return atomic_load(&a.ended) && atomic_load(&a.read) == atomic_load(&a.wrote); }

void bc_song_wave(float *out, size_t n) {
    uint64_t read = atomic_load_explicit(&a.read, memory_order_acquire), wrote = atomic_load_explicit(&a.wrote, memory_order_acquire);
    bool live = a.tape && a.rolling && atomic_load(&a.ready) && a.pos >= 0;
    for (size_t i = 0; i < n; i++) {
        const float *s = a.tape + ((read + i) % TAPE) * 2;
        out[i] = live && read + i < wrote ? (s[0] + s[1]) * 0.5f : 0.0f;
    }
}

void bc_song_volume(float v) { atomic_store(&a.music, v); }

void bc_song_veil(double low, double high) {
    atomic_store(&a.veil_low, (float)low);
    atomic_store(&a.veil_high, (float)high);
}

void bc_master(float v, float seconds) {
    atomic_store(&a.haste, (float)MIN(1.0, 1.0 / (MAX(0.001, seconds) * a.rate)));
    atomic_store(&a.master, v);
}

void bc_sample(uint32_t id, const float *data, size_t n) {
    if (id >= FILED || a.samples[id]) return;
    float *both = malloc(n * 8 + 8);
    for (size_t i = 0; i < n; i++) both[i * 2] = both[i * 2 + 1] = data[i];
    a.samples[id] = both;
    a.lengths[id] = (uint32_t)n;
}

void bc_clips(uint32_t from) {
    for (uint32_t i = 0; i < sizeof CLIPS / sizeof *CLIPS && from + i < FILED; i++) if (!a.samples[from + i]) a.samples[from + i] = clip_at(i, a.rate, &a.lengths[from + i]);
}

void bc_samples_clear(void) {
    float *old[SAMPLES];
    uint32_t n = 0;
    os_unfair_lock_lock(&a.shelf);
    for (int i = 0; i < VOICES; i++) for (uint32_t k = FILED; k < a.samples_len; k++) if (a.voices[i].data == a.samples[k]) a.voices[i] = (Voice){ 0 };
    for (int i = 0; i < LOOPS; i++) if (a.loops[i].now >= FILED || atomic_load(&a.loops[i].id) >= FILED) {
        atomic_store(&a.loops[i].gain, 0.0f);
        atomic_store(&a.loops[i].id, NOTHING);
        a.loops[i].now = NOTHING;
        a.loops[i].at = 0;
        a.loops[i].level = 0.0f;
    }
    atomic_store(&a.shot_tail, atomic_load(&a.shot_head));
    for (uint32_t k = FILED; k < a.samples_len; k++) {
        old[n++] = a.samples[k];
        a.samples[k] = NULL;
        a.lengths[k] = 0;
    }
    a.samples_len = FILED;
    os_unfair_lock_unlock(&a.shelf);
    while (n) free(old[--n]);
}

uint32_t bc_sample_file(const uint8_t *path, size_t len) {
    if (a.samples_len == SAMPLES || a.rate == 0.0) return 0;
    char name[2048] = { 0 };
    memcpy(name, path, MIN(len, sizeof name - 1));
    struct stat info;
    if (stat(name, &info)) return 0;
    double pad;
    Plain plain = { 0 };
    ExtAudioFileRef file = open_song(name, a.rate, &pad, &plain);
    if (!file) {
        close_song(NULL, &plain);
        return info.st_size < 256 ? NOTHING : 0;
    }
    size_t have = 0, room = 0, most = (size_t)(a.rate * LONGEST);
    float *data = NULL;
    while (have < most) {
        if (room - have < CHUNK) data = realloc(data, (room += CHUNK * 8) * 8);
        UInt32 n = CHUNK;
        AudioBufferList list = { 1, { { 2, CHUNK * 8, data + have * 2 } } };
        if (ExtAudioFileRead(file, &n, &list) || n == 0) break;
        have += n;
    }
    close_song(file, &plain);
    if (have == 0) {
        free(data);
        return NOTHING;
    }
    a.samples[a.samples_len] = realloc(data, have * 8);
    a.lengths[a.samples_len] = (uint32_t)have;
    return a.samples_len++;
}

static void scan(Scan *s) {
    double pad = 0.0;
    Plain plain = { 0 };
    ExtAudioFileRef file = open_song(s->path, SCAN_RATE, &pad, &plain);
    float chunk[CHUNK * 2], *peaks = NULL;
    size_t at = (size_t)llround(pad * SCAN_RATE), len = 0, room = 0;
    while (file && atomic_load(&w.turn) == s->turn) {
        UInt32 n = CHUNK;
        AudioBufferList list = { 1, { { 2, sizeof chunk, chunk } } };
        if (ExtAudioFileRead(file, &n, &list) || n == 0) break;
        size_t want = (at + n) / SCAN_STEP + 1;
        if (want > room) {
            peaks = realloc(peaks, want * 2 * sizeof *peaks);
            memset(peaks + room, 0, (want * 2 - room) * sizeof *peaks);
            room = want * 2;
        }
        for (UInt32 i = 0; i < n; i++, at++) peaks[at / SCAN_STEP] = MAX(peaks[at / SCAN_STEP], fabsf(chunk[i * 2] + chunk[i * 2 + 1]) * 0.5f);
        len = want;
    }
    close_song(file, &plain);
    os_unfair_lock_lock(&w.lock);
    if (atomic_load(&w.turn) == s->turn) {
        w.peaks = peaks;
        w.len = len ? (uint32_t)len : 1;
        peaks = NULL;
    }
    os_unfair_lock_unlock(&w.lock);
    free(peaks);
    free(s);
}

void bc_scan(const uint8_t *path, size_t len) {
    os_unfair_lock_lock(&w.lock);
    uint32_t turn = atomic_fetch_add(&w.turn, 1) + 1;
    free(w.peaks);
    w.peaks = NULL;
    w.len = 0;
    os_unfair_lock_unlock(&w.lock);
    Scan *s = calloc(1, sizeof *s + len + 1);
    s->turn = turn;
    memcpy(s->path, path, len);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{ scan(s); });
}

uint32_t bc_scanned(float *out, size_t n) {
    os_unfair_lock_lock(&w.lock);
    uint32_t len = w.len;
    if (w.peaks) memcpy(out, w.peaks, MIN(n, len) * sizeof *out);
    os_unfair_lock_unlock(&w.lock);
    return len;
}

void bc_loop(uint32_t slot, uint32_t id, float gain, float pan) {
    if (slot >= LOOPS || id >= SAMPLES) return;
    atomic_store_explicit(&a.loops[slot].gain, a.samples[id] ? gain : 0.0f, memory_order_relaxed);
    atomic_store_explicit(&a.loops[slot].pan, pan, memory_order_relaxed);
    atomic_store_explicit(&a.loops[slot].id, id, memory_order_release);
}

static void shoot(Shot shot) {
    uint32_t id = shot.id, head = atomic_load_explicit(&a.shot_head, memory_order_relaxed);
    if (id >= SAMPLES || !a.samples[id] || head - atomic_load_explicit(&a.shot_tail, memory_order_acquire) >= QUEUE) return;
    a.shots[head % QUEUE] = shot;
    atomic_store_explicit(&a.shot_head, head + 1, memory_order_release);
}

void bc_hit(uint32_t id, float gain, float pan, double at) { shoot((Shot){ id, gain, pan, at, 0, 1.0 }); }

void bc_cry(uint32_t id, float gain, double rate) { shoot((Shot){ id, gain, 0.0f, 0.0, atomic_load(&a.scene), rate }); }

static int rising(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

double bc_lag(void) {
    os_unfair_lock_lock(&g.lock);
    uint32_t n = MIN(g.report.photons, LATEST);
    double sum = 0.0;
    for (uint32_t i = 1; i <= n; i++) sum += g.photons[(g.report.photons - i) % TAPS];
    os_unfair_lock_unlock(&g.lock);
    return n ? sum / n : 0.0;
}

void bc_report(Report *out) {
    os_unfair_lock_lock(&g.lock);
    *out = g.report;
    uint32_t taps = MIN(g.report.photons, (uint32_t)TAPS);
    qsort(g.photons, taps, sizeof(double), rising);
    out->photon_ms = taps ? g.photons[taps / 2] : 0.0;
    out->lead_ms = g.leads ? g.lead_sum / g.leads : 0.0;
    out->gpu_ms = g.report.frames ? g.gpu_sum / g.report.frames : 0.0;
    os_unfair_lock_unlock(&g.lock);
    out->sounds = atomic_load(&a.heard);
    out->sound_ms = out->sounds ? atomic_load(&a.heard_us) / 1e3 / out->sounds : 0.0;
    out->stalls = atomic_load(&a.stalls);
}
