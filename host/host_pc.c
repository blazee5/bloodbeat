#include <SDL3/SDL.h>
#include <SDL3/SDL_opengl.h>
#include <math.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#ifdef _WIN32
#include <io.h>
#undef near
#undef far
#define isatty _isatty
#else
#include <unistd.h>
#endif

#define STBI_NO_STDIO
#define STB_IMAGE_STATIC
#define STB_IMAGE_IMPLEMENTATION
#include "pc/stb_image.h"
#define STB_IMAGE_WRITE_STATIC
#define STB_IMAGE_WRITE_IMPLEMENTATION
#define STBI_WRITE_NO_STDIO
#include "pc/stb_image_write.h"
#define STBTT_STATIC
#define STB_TRUETYPE_IMPLEMENTATION
#include "pc/stb_truetype.h"
#define DR_MP3_NO_STDIO
#define DR_MP3_IMPLEMENTATION
#include "pc/dr_mp3.h"
#define STB_VORBIS_NO_STDIO
#define STB_VORBIS_NO_PUSHDATA_API
#include "pc/stb_vorbis.c"
#undef L
#undef C
#undef R

#define MIN(a, b) ((a) < (b) ? (a) : (b))
#define MAX(a, b) ((a) > (b) ? (a) : (b))
#include "film.c"
#include "sounds/clips.h"

enum { ATLAS = 2048, RING = 1024, SLOTS = 8192, TAPE = 1 << 17, CHUNK = 4096, SLICE = 256, VOICES = 48, QUEUE = 64, SAMPLES = 1024, LOOPS = 4, TAPS = 1024, LATEST = 16, PICTURES = 2048, FACES = 48, CLOCKS = 4, BROUGHT = 32, THUMBS = 48, THUMB_SIDE = 640, READERS = 6, HAZES = 6, TALLEST = 16384, DUSK_W = 320, DUSK_H = 200 };
static const float HAZE = 1.7f;
enum { HANGS, HUNG, TORN, DRY };
static const double LONGEST = 120.0;
enum { NOTHING = 7, FILED = 48 };
static const double STALE = 0.25;
enum { TICKED = 1, TOUCHED = 2, CLOSED = 4 };
enum { MOVED = 1, PRESSED = 2, RELEASED = 3, SCROLLED = 4, LOST = 5, TYPED = 6, GAINED = 7 };
enum { MOUSE_LEFT = 1000, MOUSE_RIGHT = 1001 };
enum { BACKSPACE = 51, LEFT_ARROW = 123, UNNAMED = 200, PASTED = 256 };
enum { BOX = 0, COVER = 3, ARC = 4, RAMP = 6, PICTURE = 7, TORCH = 8, FILM = 9, THUMB = 10, RIBBON = 13, GORE = 15, CAPSULE = 20, BODY = 21, SHAPES = 22 };
static const float BROAD = 1.0f / 256.0f;
enum { EMPTY, WANTED, BUSY, READ, SHOWN, BROKEN };
static const float WIDE = 1280.0f, TALL = 800.0f;

typedef struct { float x, y, w, h, p[4]; uint32_t fill, edge, kind; float q, turn, wider, taller, hub[2]; } Inst;
typedef struct { double at; float x, y; uint32_t kind, code; } Touch;
typedef struct { float u, v, w, h, dx, dy, step, pad; } Slot;
typedef struct { float w, h, scale, pad; } Room;
typedef struct { double photon_ms, sound_ms, gpu_ms, lead_ms; uint32_t photons, sounds, frames, stalls; } Report;
typedef struct { uint8_t *bits; int w, h; } Image;
typedef struct { GLuint id; int w, h; } Texture;
typedef struct { char *path; uint64_t used; double at; Texture skin; Image bits; uint32_t state; } Thumb;
typedef struct { uint64_t key; Slot slot; } Kept;
typedef struct { stbtt_fontinfo info; char *path; int index; bool ok; } Face;
typedef struct { GLuint id; GLint size, scale, fade, now, was, film; } Program;

#define CALLS(X) \
    X(void, ActiveTexture, (GLenum)) \
    X(void, AttachShader, (GLuint, GLuint)) \
    X(void, BeginQuery, (GLenum, GLuint)) \
    X(void, BindBuffer, (GLenum, GLuint)) \
    X(void, BindFramebuffer, (GLenum, GLuint)) \
    X(void, BindTexture, (GLenum, GLuint)) \
    X(void, BindVertexArray, (GLuint)) \
    X(void, BlendEquation, (GLenum)) \
    X(void, BlendFunc, (GLenum, GLenum)) \
    X(void, BufferData, (GLenum, GLsizeiptr, const void *, GLenum)) \
    X(void, Clear, (GLbitfield)) \
    X(void, ClearColor, (GLfloat, GLfloat, GLfloat, GLfloat)) \
    X(GLenum, ClientWaitSync, (GLsync, GLbitfield, GLuint64)) \
    X(void, CompileShader, (GLuint)) \
    X(GLuint, CreateProgram, (void)) \
    X(GLuint, CreateShader, (GLenum)) \
    X(void, DeleteSync, (GLsync)) \
    X(void, DeleteTextures, (GLsizei, const GLuint *)) \
    X(void, Disable, (GLenum)) \
    X(void, DrawArraysInstanced, (GLenum, GLint, GLsizei, GLsizei)) \
    X(void, Enable, (GLenum)) \
    X(void, EnableVertexAttribArray, (GLuint)) \
    X(void, EndQuery, (GLenum)) \
    X(GLsync, FenceSync, (GLenum, GLbitfield)) \
    X(void, FramebufferTexture2D, (GLenum, GLenum, GLenum, GLuint, GLint)) \
    X(void, GenBuffers, (GLsizei, GLuint *)) \
    X(void, GenFramebuffers, (GLsizei, GLuint *)) \
    X(void, GenQueries, (GLsizei, GLuint *)) \
    X(void, GenTextures, (GLsizei, GLuint *)) \
    X(void, GenVertexArrays, (GLsizei, GLuint *)) \
    X(void, GenerateMipmap, (GLenum)) \
    X(void, GetIntegerv, (GLenum, GLint *)) \
    X(void, GetProgramInfoLog, (GLuint, GLsizei, GLsizei *, GLchar *)) \
    X(void, GetProgramiv, (GLuint, GLenum, GLint *)) \
    X(void, GetQueryObjectui64v, (GLuint, GLenum, GLuint64 *)) \
    X(void, GetShaderInfoLog, (GLuint, GLsizei, GLsizei *, GLchar *)) \
    X(void, GetShaderiv, (GLuint, GLenum, GLint *)) \
    X(GLint, GetUniformLocation, (GLuint, const GLchar *)) \
    X(void, LinkProgram, (GLuint)) \
    X(void, PixelStorei, (GLenum, GLint)) \
    X(void, ReadPixels, (GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, void *)) \
    X(void, Scissor, (GLint, GLint, GLsizei, GLsizei)) \
    X(void, ShaderSource, (GLuint, GLsizei, const GLchar *const *, const GLint *)) \
    X(void, TexImage2D, (GLenum, GLint, GLint, GLsizei, GLsizei, GLint, GLenum, GLenum, const void *)) \
    X(void, TexParameteri, (GLenum, GLenum, GLint)) \
    X(void, TexSubImage2D, (GLenum, GLint, GLint, GLint, GLsizei, GLsizei, GLenum, GLenum, const void *)) \
    X(void, Uniform1f, (GLint, GLfloat)) \
    X(void, Uniform1i, (GLint, GLint)) \
    X(void, Uniform2f, (GLint, GLfloat, GLfloat)) \
    X(void, UseProgram, (GLuint)) \
    X(void, VertexAttribDivisor, (GLuint, GLuint)) \
    X(void, VertexAttribIPointer, (GLuint, GLint, GLenum, GLsizei, const void *)) \
    X(void, VertexAttribPointer, (GLuint, GLint, GLenum, GLboolean, GLsizei, const void *)) \
    X(void, Viewport, (GLint, GLint, GLsizei, GLsizei))

static struct {
#define X(back, name, args) back(APIENTRY *name) args;
    CALLS(X)
#undef X
} gl;

static const char *const STAGE =
"layout(location = 0) in vec4 rect;\n"
"layout(location = 1) in vec4 extra;\n"
"layout(location = 2) in uvec3 looks;\n"
"layout(location = 3) in vec4 amount;\n"
"layout(location = 4) in vec2 hub;\n"
"uniform vec2 size;\n"
"uniform float scale;\n"
"out vec2 spot;\n"
"out vec2 uv;\n"
"flat out vec2 half_size;\n"
"flat out vec4 p;\n"
"flat out vec4 fill;\n"
"flat out vec4 edge;\n"
"flat out uint kind;\n"
"flat out float q;\n"
"vec4 tint(uint c) { return vec4((c >> 16) & 255u, (c >> 8) & 255u, c & 255u, c >> 24) / 255.0; }\n"
"void main() {\n"
"  vec2 corner = vec2(gl_VertexID & 1, gl_VertexID >> 1);\n"
"  kind = looks.z;\n"
"  vec2 lo = rect.xy, hi = rect.xy + rect.zw;\n"
"  float grow = 1.0 / scale;\n"
"  if (kind == 20u) { float reach = amount.x + 3.0 / scale; lo = min(rect.xy, rect.zw) - reach; hi = max(rect.xy, rect.zw) + reach; grow = 0.0; }\n"
"  if (kind == 0u) grow += extra.z;\n"
"  if (kind == 2u || kind == 7u || kind == 13u) grow = 0.0;\n"
"  vec2 mid = (lo + hi) * 0.5;\n"
"  half_size = (hi - lo) * 0.5;\n"
"  vec2 local = (corner * 2.0 - 1.0) * (half_size + grow);\n"
"  vec2 at = mid + (kind == 7u || kind == 11u ? vec2(cos(extra.x) * local.x - sin(extra.x) * local.y, sin(extra.x) * local.x + cos(extra.x) * local.y) : local);\n"
"  if (kind == 0u || kind == 3u || kind == 6u || kind == 10u) at.x -= extra.w * local.y;\n"
"  if (kind == 2u) at.x -= amount.x * local.y;\n"
"  vec2 arm = (at - hub) * (1.0 + amount.zw);\n"
"  at = hub + vec2(cos(amount.y) * arm.x - sin(amount.y) * arm.y, sin(amount.y) * arm.x + cos(amount.y) * arm.y);\n"
"  gl_Position = vec4(at.x / size.x * 2.0 - 1.0, 1.0 - at.y / size.y * 2.0, 0.0, 1.0);\n"
"  spot = kind == 20u ? at : local;\n"
"  p = kind == 20u ? rect : extra;\n"
"  fill = tint(looks.x);\n"
"  edge = tint(looks.y);\n"
"  uv = kind == 2u ? (extra.xy + corner * extra.zw) / 2048.0 : kind == 13u ? vec2(corner.x, mix(extra.x, extra.y, corner.y)) : corner;\n"
"  q = amount.x;\n"
"}\n";

static const char *const COMMON =
"in vec2 spot;\n"
"in vec2 uv;\n"
"flat in vec2 half_size;\n"
"flat in vec4 p;\n"
"flat in vec4 fill;\n"
"flat in vec4 edge;\n"
"#ifdef ONLY\n"
"const uint kind = ONLY;\n"
"#else\n"
"flat in uint kind;\n"
"#endif\n"
"flat in float q;\n"
"uniform float scale;\n"
"out vec4 colour;\n"
"float leg(vec2 at, vec2 a, vec2 b) { vec2 d = b - a; float t = clamp(dot(at - a, d) / max(dot(d, d), 1e-6), 0.0, 1.0); return length(at - a - d * t); }\n"
"vec4 over(vec4 c, float a) { a *= c.a; return vec4(c.rgb * a, a); }\n";

static const char *const PAINT =
"uniform float fade;\n"
"uniform vec2 now_size;\n"
"uniform vec2 was_size;\n"
"uniform sampler2D atlas;\n"
"uniform sampler2D now;\n"
"uniform sampler2D now_soft;\n"
"uniform sampler2D was;\n"
"uniform sampler2D was_soft;\n"
"uniform sampler2D picture;\n"
"uniform sampler2D film;\n"
"uniform vec2 film_size;\n"
"float box(vec2 at, vec2 b, float r) { vec2 k = abs(at) - b + r; return min(max(k.x, k.y), 0.0) + length(max(k, 0.0)) - r; }\n"
"vec2 filling(vec2 at, vec2 room, vec2 image) { vec2 k = room / image; vec2 part = k / max(k.x, k.y); return (at - 0.5) * part + 0.5; }\n"
"float sat(float k) { return clamp(k, 0.0, 1.0); }\n"
"float speck(float seed, float j, float k) { return fract(sin(seed * 12.9898 + j * 78.233 + k * 37.719) * 43758.5453); }\n"
"vec4 gore(vec2 at, vec4 p, float reach, vec4 ink, float px) {\n"
"  float r = p.x, part = p.y, seed = p.z, flown = 1.0 - exp(-5.5 * part), fast = exp(-6.0 * part), left = 1.0 - part * part * part;\n"
"  vec2 seat = at - vec2(0.0, r * 1.6 * part * part), rise = vec2(0.0);\n"
"  vec3 mass = vec3(0.0);\n"
"  float turn = atan(seat.y, seat.x) * 2.8647890, wide = asin(min(1.0, 0.92 * r / max(length(seat), 1e-4))) * 2.8647890;\n"
"  int from = length(seat) > 0.92 * r ? int(ceil(turn - wide - 1.7)) : 0, to = part <= 0.0 ? from : length(seat) > 0.92 * r ? int(floor(turn + wide)) + 1 : 18;\n"
"  for (int j = from; j <= to; j++) {\n"
"    float size = r * (1.0 - smoothstep(0.0, 0.34, part));\n"
"    vec2 d = at;\n"
"    if (j < to) {\n"
"      float k = float((j + 36) % 18), luck = speck(seed, k, 3.0), far = r * reach * (0.25 + 0.95 * speck(seed, k, 2.0)) * (1.15 - 0.45 * luck), tail = far * fast * 1.1 * flown * (1.0 + part * 2.0);\n"
"      vec2 way = vec2(cos((k + 1.7 * speck(seed, k, 1.0)) / 2.8647890), sin((k + 1.7 * speck(seed, k, 1.0)) / 2.8647890));\n"
"      d = seat - way * (r * 0.5 + far * flown);\n"
"      float back = clamp(-dot(d, way), 0.0, tail);\n"
"      d += way * back;\n"
"      size = r * (0.11 + 0.34 * luck * luck * luck) * sqrt(left) * min(1.0, 0.5 + part * 7.0) * (1.0 - 0.5 * back / max(tail, r * 0.3));\n"
"    }\n"
"    float w = 1.0 - dot(d, d) / (4.0 * max(size * size, 1e-4));\n"
"    if (w <= 0.0 || size < px * 0.4) continue;\n"
"    mass += w * w * w * vec3(1.0, size * size, size * size * size);\n"
"    rise -= 1.5 * w * w * d / (size * size);\n"
"  }\n"
"  float cover = clamp((mass.x - 0.4219) / max(length(rise) * px, 1e-4) + 0.5, 0.0, 1.0);\n"
"  if (cover <= 0.0) return vec4(0.0);\n"
"  float deep = mass.z / max(mass.y, 1e-4), root = pow(mass.x, 1.0 / 3.0), dome = sqrt(max(4.0 * root - 3.0, 0.0025));\n"
"  vec2 lean = -deep * rise * (mass.x < 1.0 ? 2.0 / (3.0 * root * root * dome) : 0.32 / mass.x);\n"
"  vec3 n = normalize(vec3(lean, 1.0));\n"
"  float lit = sat(dot(n, vec3(-0.433, -0.674, 0.597))), edge = 1.0 - n.z;\n"
"  vec3 c = ink.rgb * mix(0.24, 1.0, lit * 0.88 + 0.12);\n"
"  c += mix(ink.rgb, vec3(1.0), 0.15) * pow(edge, 2.6) * sat(n.y * 0.7 + 0.35) * 0.75;\n"
"  c *= 1.0 - 0.45 * pow(edge, 6.0) * sat(-n.y);\n"
"  vec2 pane = abs(vec2(0.86 * (n.x + 0.36) + 0.5 * (n.y + 0.46), 0.86 * (n.y + 0.46) - 0.5 * (n.x + 0.36))) - vec2(0.17, 0.085);\n"
"  float arc = (1.0 - smoothstep(0.03, 0.1, abs(length(n.xy) - 0.8))) * smoothstep(0.8, 0.98, dot(normalize(n.xy + 0.0001), vec2(0.62, 0.78)));\n"
"  c = mix(c, vec3(1.0, 0.97, 0.96), 0.94 * (1.0 - smoothstep(0.0, 0.055, max(pane.x, pane.y))));\n"
"  c += vec3(1.0, 0.62, 0.6) * arc * 0.5;\n"
"  return over(vec4(clamp(c, 0.0, 1.0), ink.a), cover);\n"
"}\n"
"vec3 hazed(sampler2D sharp, sampler2D soft, vec2 at, float k) {\n"
"  ivec2 size = textureSize(soft, 0);\n"
"  float want = k * float(max(size.x, size.y)) * 0.022;\n"
"  vec3 c = want < 1.0 ? texture(sharp, at).rgb : vec3(0.0);\n"
"  return want > 0.0 ? mix(c, textureLod(soft, at, log2(max(want, 1.0))).rgb, min(want, 1.0)) : c;\n"
"}\n"
"vec4 shade() {\n"
"  float px = 1.0 / scale;\n"
"  if (kind == 2u) return over(fill, texture(atlas, uv).r);\n"
"  if (kind == 7u) {\n"
"    if (p.w > p.z && (gl_FragCoord.x < p.z * scale || gl_FragCoord.x > p.w * scale)) return vec4(0.0);\n"
"    vec4 c = texture(picture, uv, -0.5);\n"
"    return vec4(c.rgb * fill.rgb, c.a * p.y) * fill.a;\n"
"  }\n"
"  if (kind == 13u) {\n"
"    vec4 c = texture(picture, uv, -0.5), k = mix(fill, edge, spot.y / half_size.y * 0.5 + 0.5);\n"
"    return vec4(c.rgb * k.rgb, c.a * p.z) * k.a;\n"
"  }\n"
"  if (kind == 8u) {\n"
"    float d = length(spot + half_size - p.xy);\n"
"    return vec4(0.0, 0.0, 0.0, mix(smoothstep(p.z, p.z * 1.4, d), 1.0, p.w));\n"
"  }\n"
"  if (kind == 9u) return over(vec4(texture(film, filling(uv, half_size * 2.0, film_size)).rgb * fill.rgb, fill.a), 1.0);\n"
"  if (kind == 3u) {\n"
"    vec2 room = half_size * 2.0;\n"
"    vec3 c = hazed(now, now_soft, filling(uv, room, now_size), p.y);\n"
"    if (fade < 1.0) c = mix(hazed(was, was_soft, filling(uv, room, was_size), p.y), c, fade);\n"
"    float d = box(spot, half_size, p.x);\n"
"    return over(vec4(c * fill.rgb, fill.a), clamp(0.5 - d / px, 0.0, 1.0));\n"
"  }\n"
"  if (kind == 4u) {\n"
"    float r = half_size.x - p.z * 0.5;\n"
"    float turn = fract((atan(spot.x, -spot.y) / 6.2831853) - p.x + 1.0);\n"
"    float d = abs(length(spot) - r) - p.z * 0.5;\n"
"    float ends = p.y >= 1.0 ? 1.0 : clamp(0.5 + min(turn, p.y - turn) * 6.2831853 * r / px, 0.0, 1.0);\n"
"    return over(mix(fill, edge, turn), clamp(0.5 - d / px, 0.0, 1.0) * ends);\n"
"  }\n"
"  if (kind == 5u) {\n"
"    float c = cos(p.x), n = sin(p.x);\n"
"    vec2 at = vec2(c * spot.x + n * spot.y, abs(c * spot.y - n * spot.x));\n"
"    float k = half_size.x * (1.0 - p.w);\n"
"    float d = leg(at, vec2(k * 0.38, 0.0), vec2(-k * 0.3, k * 0.66)) - p.y * 0.5;\n"
"    return over(fill, clamp(0.5 - d / max(px, p.z), 0.0, 1.0));\n"
"  }\n"
"  if (kind == 6u) return over(mix(fill, edge, p.x > 0.5 ? uv.x : uv.y), clamp(0.5 - box(spot, half_size, min(p.y, min(half_size.x, half_size.y))) / px, 0.0, 1.0));\n"
"  if (kind == 10u) return over(vec4(texture(picture, filling(vec2((spot.x - p.w * spot.y) / (half_size.x + abs(p.w) * half_size.y) * 0.5 + 0.5, uv.y), vec2(half_size.x + abs(p.w) * half_size.y, half_size.y), vec2(p.y, 1.0)), -0.5).rgb * fill.rgb, fill.a), clamp(0.5 - box(spot, half_size, p.x) / px, 0.0, 1.0));\n"
"  if (kind == 12u) {\n"
"    float y = clamp(spot.y / half_size.y, -1.0, 1.0);\n"
"    float f = abs(spot.x) - half_size.x * 1.299 * (1.0 + y) * sqrt((1.0 - y) * 0.5);\n"
"    return over(mix(fill, edge, uv.y), clamp(0.5 - f / max(fwidth(f), 1e-4), 0.0, 1.0));\n"
"  }\n"
"  if (kind == 14u) {\n"
"    float f = max((abs(spot.x) * 2.0 * half_size.y - half_size.x * (spot.y + half_size.y)) / length(vec2(half_size.x, 2.0 * half_size.y)), spot.y - half_size.y);\n"
"    return over(fill, clamp(0.5 - f / px, 0.0, 1.0) - (p.x > 0.0 ? clamp(0.5 - (f + p.x) / px, 0.0, 1.0) : 0.0));\n"
"  }\n"
"#ifdef ONLY\n"
"  if (kind == 15u) return gore(spot, p, q, fill, px);\n"
"#endif\n"
"  float d = box(spot, half_size, kind == 11u ? 0.0 : min(p.x, min(half_size.x, half_size.y)));\n"
"  if (kind == 11u) return over(fill, clamp(0.5 - d / px, 0.0, 1.0));\n"
"  if (p.z > 0.0) { float a = clamp(0.5 - d / (p.z * 2.0), 0.0, 1.0); return over(fill, a * a * (3.0 - 2.0 * a)); }\n"
"  float cover = clamp(0.5 - d / px, 0.0, 1.0);\n"
"  if (p.y <= 0.0) return over(fill, cover);\n"
"  float inner = clamp(0.5 - (d + p.y) / px, 0.0, 1.0);\n"
"  return over(fill, inner) + over(edge, cover - inner);\n"
"}\n"
"void main() { colour = shade(); }\n";

static const char *const CARVE =
"void main() { colour = vec4(clamp(1.0 - leg(spot, p.xy, p.zw) / (q + 2.0 / scale), 0.0, 1.0)); }\n";

static const char *const SETTLE =
"uniform sampler2D mask, picture;\n"
"void main() {\n"
"  float px = 1.0 / scale, r = p.x;\n"
"  float d = (1.0 - texelFetch(mask, ivec2(gl_FragCoord.xy), 0).r) * (r + 2.0 * px);\n"
"  float cover = clamp(0.5 - (d - r) / px, 0.0, 1.0);\n"
"  float inner = clamp(0.5 - (d - r + p.y) / px, 0.0, 1.0);\n"
"  vec4 lit = fill;\n"
"  lit.rgb *= 1.0 + 0.55 * (1.0 - clamp(d / r, 0.0, 1.0));\n"
"  colour = (over(lit, inner) + over(edge, cover - inner)) * q;\n"
"  if (p.z > 0.0) {\n"
"    vec4 c = textureLod(picture, vec2(0.5, d / r), log2(max(float(textureSize(picture, 0).y) * px / r, 1.0))), rim = over(edge, cover - inner);\n"
"    colour = (rim + vec4(c.rgb * fill.rgb, c.a) * fill.a * cover * (1.0 - rim.a)) * q;\n"
"  }\n"
"}\n";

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

static struct {
    SDL_Window *window;
    SDL_GLContext context;
    Program paint, carve, settle, alone[SHAPES];
    GLuint array, buffer, mask_frame, target_frame, clocks[CLOCKS];
    uint32_t clock_head, clock_tail;
    GLsync fence;
    Texture atlas, mask, target, now, now_soft, was, was_soft, film;
    char *brought[BROUGHT];
    uint32_t brought_len;
    double cover_at;
    _Atomic uint32_t cover_want;
    SDL_Mutex *cover_lock;
    Image cover_sharp, cover_soft[HAZES];
    uint32_t pen_x, pen_y, shelf;
    Kept kept[SLOTS];
    uint32_t kept_len;
    Face faces[FACES];
    uint32_t faces_len;
    double next, due, tap;
    char *still;
    _Atomic uint32_t stilled;
    Uint32 picked;
    bool aiming, grabbed, quiet, veiled;
    float sense, spot_x, spot_y;
    Texture pictures[PICTURES];
    uint32_t pictures_len;
    GLint tallest;
    Touch touches[RING];
    uint32_t head, tail, flags;
    float scale, small;
    uint32_t times, most, sync;
    Report report;
    double photons[TAPS], gpu_sum, lead_sum;
} g = { .scale = 1.0f, .times = 1 };

static struct {
    Thumb all[THUMBS];
    SDL_Mutex *lock;
    SDL_Semaphore *work;
    uint64_t frame;
} t;

typedef struct Page { struct Page *next; char *path; uint32_t spot, turn, most; } Page;

static struct {
    SDL_Mutex *lock;
    SDL_Semaphore *work;
    Page *first, *last;
    Image bits[PICTURES];
    Room sizes[PICTURES];
    uint8_t hung[PICTURES];
    uint32_t turn;
} r;

typedef struct { uint32_t id; float gain, pan; double at; uint32_t scene; double rate; } Shot;
typedef struct { float cut; double z[2][2]; } Sieve;
typedef struct { const float *data; uint32_t len; double at; float left, right; uint32_t scene; double rate; } Voice;
typedef struct { _Atomic uint32_t id; _Atomic float gain, pan; uint32_t now, at; float level; } Loop;
typedef struct { float *in, *tail, *jolt; size_t have, room, felt; int64_t base, hop, lap, seek, spare; double song, slow, fast; bool warm; } Stretch;
typedef struct { float in[(CHUNK + 8) * 2]; size_t have; double at; } Glide;
typedef struct { SDL_AudioStream *bend; void *file; stb_vorbis *ogg; drmp3 *mp3; float *wav; size_t wav_len, wav_at; int channels; bool dry; } Song;

static struct {
    SDL_AudioStream *stream;
    double rate, latency, clock, passed, asked;
    SDL_Thread *worker;
    bool alive;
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
    SDL_SpinLock lock;
    _Atomic uint32_t seq;
    double mark_host, mark_ms, mark_speed;
    bool mark_rolling;
    _Atomic float music, master, haste;
    float mastered;
    float music_now;
    _Atomic float veil_low, veil_high;
    Sieve low, high;
    float *samples[SAMPLES];
    SDL_SpinLock shelf;
    uint32_t lengths[SAMPLES], samples_len;
    Loop loops[LOOPS];
    Shot shots[QUEUE];
    _Atomic uint32_t shot_head, shot_tail, scene;
    Voice voices[VOICES];
    _Atomic uint32_t stalls, heard;
    _Atomic uint64_t heard_us;
} a = { .music = 1.0f, .veil_low = 22049.0f, .low = { .cut = 22049.0f }, .pitch = 1.0, .tempo = 1.0, .now = 1.0, .last = 1.0, .mark_speed = 1.0, .samples_len = FILED, .scene = 1 };

enum { SCAN_RATE = 16000, SCAN_STEP = 64 };

typedef struct { uint32_t turn; char *path; } Scan;

static struct {
    SDL_SpinLock lock;
    _Atomic uint32_t turn;
    float *peaks;
    uint32_t len;
} w;

double bc_now(void) { return SDL_GetTicksNS() * 1e-9; }

int64_t bc_wall(void) { return time(NULL); }

int64_t bc_zone(void) {
    time_t now = time(NULL);
    struct tm here = *localtime(&now), there = *gmtime(&now);
    int days = here.tm_year != there.tm_year ? here.tm_year - there.tm_year : here.tm_yday - there.tm_yday;
    return (days * 24 + here.tm_hour - there.tm_hour) * 3600 + (here.tm_min - there.tm_min) * 60;
}

static char *text_of(const uint8_t *bytes, size_t len) {
    char *out = calloc(len + 1, 1);
    memcpy(out, bytes, len);
    return out;
}

static void push(Touch t) {
    uint32_t next = (g.head + 1) % RING;
    if (next == g.tail) return;
    g.touches[g.head] = t;
    g.head = next;
    g.flags |= TOUCHED;
}

static uint32_t key_code(SDL_Scancode key) {
    static const uint8_t table[] = {
        [SDL_SCANCODE_A] = 1, [SDL_SCANCODE_S] = 2, [SDL_SCANCODE_D] = 3, [SDL_SCANCODE_F] = 4, [SDL_SCANCODE_H] = 5, [SDL_SCANCODE_G] = 6, [SDL_SCANCODE_Z] = 7, [SDL_SCANCODE_X] = 8,
        [SDL_SCANCODE_C] = 9, [SDL_SCANCODE_V] = 10, [SDL_SCANCODE_NONUSBACKSLASH] = 11, [SDL_SCANCODE_B] = 12, [SDL_SCANCODE_Q] = 13, [SDL_SCANCODE_W] = 14, [SDL_SCANCODE_E] = 15,
        [SDL_SCANCODE_R] = 16, [SDL_SCANCODE_Y] = 17, [SDL_SCANCODE_T] = 18, [SDL_SCANCODE_1] = 19, [SDL_SCANCODE_2] = 20, [SDL_SCANCODE_3] = 21, [SDL_SCANCODE_4] = 22, [SDL_SCANCODE_6] = 23,
        [SDL_SCANCODE_5] = 24, [SDL_SCANCODE_EQUALS] = 25, [SDL_SCANCODE_9] = 26, [SDL_SCANCODE_7] = 27, [SDL_SCANCODE_MINUS] = 28, [SDL_SCANCODE_8] = 29, [SDL_SCANCODE_0] = 30,
        [SDL_SCANCODE_RIGHTBRACKET] = 31, [SDL_SCANCODE_O] = 32, [SDL_SCANCODE_U] = 33, [SDL_SCANCODE_LEFTBRACKET] = 34, [SDL_SCANCODE_I] = 35, [SDL_SCANCODE_P] = 36, [SDL_SCANCODE_RETURN] = 37,
        [SDL_SCANCODE_L] = 38, [SDL_SCANCODE_J] = 39, [SDL_SCANCODE_APOSTROPHE] = 40, [SDL_SCANCODE_K] = 41, [SDL_SCANCODE_SEMICOLON] = 42, [SDL_SCANCODE_BACKSLASH] = 43, [SDL_SCANCODE_COMMA] = 44,
        [SDL_SCANCODE_SLASH] = 45, [SDL_SCANCODE_N] = 46, [SDL_SCANCODE_M] = 47, [SDL_SCANCODE_PERIOD] = 48, [SDL_SCANCODE_TAB] = 49, [SDL_SCANCODE_SPACE] = 50, [SDL_SCANCODE_GRAVE] = 51,
        [SDL_SCANCODE_BACKSPACE] = 52, [SDL_SCANCODE_ESCAPE] = 54, [SDL_SCANCODE_LSHIFT] = 57, [SDL_SCANCODE_RSHIFT] = 61, [SDL_SCANCODE_KP_ENTER] = 77, [SDL_SCANCODE_F3] = 100, [SDL_SCANCODE_F4] = 119, [SDL_SCANCODE_F2] = 121, [SDL_SCANCODE_F1] = 123,
        [SDL_SCANCODE_F5] = 97, [SDL_SCANCODE_F6] = 98, [SDL_SCANCODE_F7] = 99, [SDL_SCANCODE_F8] = 101, [SDL_SCANCODE_F9] = 102, [SDL_SCANCODE_F10] = 110, [SDL_SCANCODE_F11] = 104,
        [SDL_SCANCODE_F12] = 112, [SDL_SCANCODE_INSERT] = 115, [SDL_SCANCODE_HOME] = 116, [SDL_SCANCODE_PAGEUP] = 117, [SDL_SCANCODE_DELETE] = 118, [SDL_SCANCODE_END] = 120,
        [SDL_SCANCODE_PAGEDOWN] = 122, [SDL_SCANCODE_NUMLOCKCLEAR] = 72, [SDL_SCANCODE_KP_PERIOD] = 66, [SDL_SCANCODE_KP_MULTIPLY] = 68, [SDL_SCANCODE_KP_PLUS] = 70, [SDL_SCANCODE_KP_DIVIDE] = 76,
        [SDL_SCANCODE_KP_MINUS] = 79, [SDL_SCANCODE_KP_0] = 83, [SDL_SCANCODE_KP_1] = 84, [SDL_SCANCODE_KP_2] = 85, [SDL_SCANCODE_KP_3] = 86, [SDL_SCANCODE_KP_4] = 87, [SDL_SCANCODE_KP_5] = 88,
        [SDL_SCANCODE_KP_6] = 89, [SDL_SCANCODE_KP_7] = 90, [SDL_SCANCODE_KP_8] = 92, [SDL_SCANCODE_KP_9] = 93,
        [SDL_SCANCODE_LEFT] = 124, [SDL_SCANCODE_RIGHT] = 125, [SDL_SCANCODE_DOWN] = 126, [SDL_SCANCODE_UP] = 127,
    };
    return (size_t)key < sizeof table && table[key] ? table[key] - 1u : UNNAMED + (uint32_t)key;
}

static float reach(void) { return SDL_GetWindowPixelDensity(g.window) / g.scale; }

static void put_pointer(void) { SDL_WarpMouseInWindow(g.window, g.spot_x / reach(), g.spot_y / reach()); }

static void let_go(void) {
    if (g.aiming) {
        if (!g.veiled) SDL_ShowCursor();
        SDL_StartTextInput(g.window);
    }
    g.aiming = false;
    if (!g.grabbed) return;
    g.grabbed = false;
    SDL_SetWindowRelativeMouseMode(g.window, false);
    put_pointer();
}

static Texture texture(int w, int h, GLint inside, GLenum format, GLenum type, const void *bits, bool mips) {
    Texture t = { 0, w, h };
    gl.GenTextures(1, &t.id);
    gl.BindTexture(GL_TEXTURE_2D, t.id);
    gl.TexImage2D(GL_TEXTURE_2D, 0, inside, w, h, 0, format, type, bits);
    if (mips) gl.GenerateMipmap(GL_TEXTURE_2D);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, mips ? GL_LINEAR_MIPMAP_LINEAR : GL_LINEAR);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE);
    gl.TexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
    return t;
}

static Texture upload_haze(const Image *levels) {
    Texture t = texture(levels[0].w, levels[0].h, GL_RGBA8, GL_RGBA, GL_UNSIGNED_BYTE, levels[0].bits, true);
    for (int i = 1; i < HAZES && levels[i].bits; i++) gl.TexImage2D(GL_TEXTURE_2D, i, GL_RGBA8, levels[i].w, levels[i].h, 0, GL_RGBA, GL_UNSIGNED_BYTE, levels[i].bits);
    return t;
}

static Texture upload(Image image, bool mips) { return texture(image.w, image.h, GL_RGBA8, GL_RGBA, GL_UNSIGNED_BYTE, image.bits, mips); }

static void forget(Texture t) {
    if (t.id) gl.DeleteTextures(1, &t.id);
}

static GLuint shader(GLenum kind, const char *head, const char *body, uint32_t only) {
    GLuint id = gl.CreateShader(kind);
    char first[64] = "#version 330 core\n";
    if (only < SHAPES) SDL_snprintf(first, sizeof first, "#version 330 core\n#define ONLY %uu\n", only);
    const char *parts[] = { first, head, body };
    gl.ShaderSource(id, 3, parts, NULL);
    gl.CompileShader(id);
    GLint ok = 0;
    gl.GetShaderiv(id, GL_COMPILE_STATUS, &ok);
    if (ok) return id;
    char why[2048];
    gl.GetShaderInfoLog(id, sizeof why, NULL, why);
    fprintf(stderr, "%s\n", why);
    return 0;
}

static Program program(const char *body, uint32_t only) {
    Program p = { .id = gl.CreateProgram() };
    GLuint stage = shader(GL_VERTEX_SHADER, STAGE, "", SHAPES), paint = shader(GL_FRAGMENT_SHADER, COMMON, body, only);
    if (!stage || !paint) return (Program){ 0 };
    gl.AttachShader(p.id, stage);
    gl.AttachShader(p.id, paint);
    gl.LinkProgram(p.id);
    GLint ok = 0;
    gl.GetProgramiv(p.id, GL_LINK_STATUS, &ok);
    if (!ok) {
        char why[2048];
        gl.GetProgramInfoLog(p.id, sizeof why, NULL, why);
        fprintf(stderr, "%s\n", why);
        return (Program){ 0 };
    }
    gl.UseProgram(p.id);
    static const char *const names[] = { "atlas", "now", "now_soft", "was", "was_soft", "picture", "mask", "film" };
    for (int i = 0; i < 8; i++) gl.Uniform1i(gl.GetUniformLocation(p.id, names[i]), i);
    p.size = gl.GetUniformLocation(p.id, "size");
    p.scale = gl.GetUniformLocation(p.id, "scale");
    p.fade = gl.GetUniformLocation(p.id, "fade");
    p.now = gl.GetUniformLocation(p.id, "now_size");
    p.was = gl.GetUniformLocation(p.id, "was_size");
    p.film = gl.GetUniformLocation(p.id, "film_size");
    return p;
}

static const uint32_t LONE[] = { BOX, COVER, ARC, RAMP, PICTURE, TORCH, FILM, GORE };

static const Program *program_of(const Inst *i, float room) {
    if (i->kind == CAPSULE) return &g.carve;
    if (i->kind == BODY) return &g.settle;
    bool broad = i->w * (1.0f + i->wider) * i->h * (1.0f + i->taller) > room * BROAD;
    return (broad || i->kind == GORE) && g.alone[i->kind].id ? &g.alone[i->kind] : &g.paint;
}

static void clear_atlas(void) {
    forget(g.atlas);
    uint8_t *none = calloc(ATLAS, ATLAS);
    g.atlas = texture(ATLAS, ATLAS, GL_R8, GL_RED, GL_UNSIGNED_BYTE, none, false);
    free(none);
    g.pen_x = g.pen_y = 1;
    g.shelf = 0;
    g.kept_len = 0;
    memset(g.kept, 0, sizeof g.kept);
}

#ifdef __linux__
enum { X_KEY_PRESS = 2, X_MOTION = 6, X_GENERIC = 35, FOREIGN = 10000 };
typedef struct { int type; unsigned long serial; int sent; void *display; unsigned long window, root, below, time; } Struck;
typedef struct { int type; unsigned long serial; int sent; void *display; int extension, sort; unsigned long time; } Noted;
typedef struct { int type; unsigned long serial; int sent; void *display; int extension, sort; unsigned int cookie; Noted *note; } Sealed;

static uint32_t lag;

static bool overhear(void *none, XEvent *e) {
    int type = *(int *)e;
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    uint32_t now = (uint32_t)(t.tv_sec * 1000 + t.tv_nsec / 1000000), at = now;
    if (type >= X_KEY_PRESS && type <= X_MOTION) at = (uint32_t)((Struck *)e)->time;
    if (type == X_GENERIC) at = (uint32_t)((Sealed *)e)->note->time;
    lag = now - at;
    lag = lag > FOREIGN || !lag ? 0 : lag - 1;
    return true;
}

static bool backdate(void *none, SDL_Event *e) {
    if (e->type == SDL_EVENT_KEY_DOWN || e->type == SDL_EVENT_KEY_UP || (e->type >= SDL_EVENT_MOUSE_MOTION && e->type <= SDL_EVENT_MOUSE_BUTTON_UP))
        e->common.timestamp = SDL_GetTicksNS() - (g.aiming ? 0 : (Uint64)lag * SDL_NS_PER_MS);
    return true;
}
#endif

static bool start(void) {
    SDL_SetHint(SDL_HINT_MOUSE_FOCUS_CLICKTHROUGH, "1");
    SDL_SetHint(SDL_HINT_WINDOWS_RAW_KEYBOARD, "1");
    SDL_SetHint(SDL_HINT_VIDEO_ALLOW_SCREENSAVER, "0");
    SDL_SetAppMetadata("Bloodbeat", "0.14.0", "io.github.blazee5.bloodbeat");
    if (!SDL_Init(SDL_INIT_VIDEO)) return false;
#ifdef __linux__
    if (!SDL_strcmp(SDL_GetCurrentVideoDriver(), "x11")) {
        SDL_SetX11EventHook(overhear, NULL);
        SDL_AddEventWatch(backdate, NULL);
    }
#endif
    return true;
}

static void put_icon(void) {
    static const uint8_t file[] = {
#embed "pc/icon.png"
    };
    int w = 0, h = 0, kinds = 0;
    uint8_t *bits = stbi_load_from_memory(file, sizeof file, &w, &h, &kinds, 4);
    SDL_Surface *icon = bits ? SDL_CreateSurfaceFrom(w, h, SDL_PIXELFORMAT_RGBA32, bits, w * 4) : NULL;
    if (icon) SDL_SetWindowIcon(g.window, icon);
    SDL_DestroySurface(icon);
    free(bits);
}

static bool prepare(float w, float h, SDL_WindowFlags more) {
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_PROFILE_MASK, SDL_GL_CONTEXT_PROFILE_CORE);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MAJOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_CONTEXT_MINOR_VERSION, 3);
    SDL_GL_SetAttribute(SDL_GL_ALPHA_SIZE, 0);
    SDL_GL_SetAttribute(SDL_GL_DEPTH_SIZE, 0);
    g.window = SDL_CreateWindow("Bloodbeat", (int)w, (int)h, SDL_WINDOW_OPENGL | SDL_WINDOW_HIGH_PIXEL_DENSITY | more);
    if (!g.window || !(g.context = SDL_GL_CreateContext(g.window))) return false;
#define X(back, name, args) \
    if (!(gl.name = (back(APIENTRY *) args)SDL_GL_GetProcAddress("gl" #name))) return SDL_SetError("OpenGL 3.3 is not available: no gl" #name);
    CALLS(X)
#undef X
    gl.PixelStorei(GL_UNPACK_ALIGNMENT, 1);
    gl.GetIntegerv(GL_MAX_TEXTURE_SIZE, &g.tallest);
    g.paint = program(PAINT, SHAPES);
    g.carve = program(CARVE, SHAPES);
    g.settle = program(SETTLE, SHAPES);
    bool made = g.paint.id && g.carve.id && g.settle.id;
    for (size_t i = 0; i < SDL_arraysize(LONE); i++) made = (g.alone[LONE[i]] = program(PAINT, LONE[i])).id && made;
    if (!made) return SDL_SetError("the shaders do not compile");
    gl.GenVertexArrays(1, &g.array);
    gl.BindVertexArray(g.array);
    gl.GenBuffers(1, &g.buffer);
    gl.BindBuffer(GL_ARRAY_BUFFER, g.buffer);
    for (GLuint i = 0; i < 5; i++) {
        gl.EnableVertexAttribArray(i);
        gl.VertexAttribDivisor(i, 1);
    }
    gl.GenFramebuffers(1, &g.mask_frame);
    gl.GenQueries(CLOCKS, g.clocks);
    uint8_t dark[] = { 0x14, 0x14, 0x1A, 0xFF };
    g.now = g.now_soft = g.was = g.was_soft = upload((Image){ dark, 1, 1 }, false);
    g.cover_lock = SDL_CreateMutex();
    clear_atlas();
    return true;
}

static void fit(void) {
    float scale = SDL_GetWindowDisplayScale(g.window);
    int w = 0, h = 0;
    SDL_GetWindowSizeInPixels(g.window, &w, &h);
    if (scale <= 0.0f || w <= 0 || h <= 0) return;
    scale *= MAX(0.25f, floorf(MIN(w / scale / WIDE, h / scale / TALL) * (g.small > 0.0f ? g.small : 1.0f) * 64.0f) / 64.0f);
    if (scale == g.scale) return;
    g.scale = scale;
    clear_atlas();
}

static double refresh(void) {
    const SDL_DisplayMode *mode = SDL_GetCurrentDisplayMode(SDL_GetDisplayForWindow(g.window));
    return mode && mode->refresh_rate > 0.0f ? mode->refresh_rate : 60.0;
}

uint32_t bc_full(uint32_t on) {
    if (on < 2) SDL_SetWindowFullscreen(g.window, on == 1);
    return on < 2 ? on : (SDL_GetWindowFlags(g.window) & SDL_WINDOW_FULLSCREEN) != 0;
}

void bc_zoom(float k) { g.small = k; }

void bc_frames(uint32_t times, uint32_t most, uint32_t sync) {
    g.times = times;
    g.most = most;
    g.sync = SDL_GL_SetSwapInterval(sync > 0) || !sync ? sync : 0;
}

double bc_hertz(void) {
    double screen = refresh();
    double rate = g.sync == 2 ? MIN(screen * 0.985, MAX(screen - 2.0, 1.0)) : g.times ? screen * g.times : MAX(g.most, 1);
    return SDL_GetWindowFlags(g.window) & SDL_WINDOW_INPUT_FOCUS ? rate : MIN(rate, 60.0);
}

static uint32_t give_up(void) {
    fprintf(stderr, "%s\n", SDL_GetError());
    return 0;
}

uint32_t bc_open(float w, float h) {
    if (!start()) return give_up();
    SDL_DisplayID screen = SDL_GetPrimaryDisplay();
    float grow = MAX(1.0f, SDL_GetDisplayContentScale(screen));
    SDL_Rect room = { 0, 0, 1 << 14, 1 << 14 };
    SDL_GetDisplayUsableBounds(screen, &room);
    if (!prepare(MIN(w * grow, room.w * 0.9f), MIN(h * grow, room.h * 0.9f), SDL_WINDOW_RESIZABLE)) return give_up();
    put_icon();
    SDL_SetWindowMinimumSize(g.window, (int)MIN(900 * grow, room.w * 0.9f), (int)MIN(600 * grow, room.h * 0.9f));
    SDL_StartTextInput(g.window);
    SDL_RaiseWindow(g.window);
    fit();
    return 1;
}

uint32_t bc_open_offscreen(uint32_t w, uint32_t h, float scale) {
    if (!start() || !prepare(64, 64, SDL_WINDOW_HIDDEN)) return give_up();
    g.scale = scale;
    g.target = texture((int)w, (int)h, GL_RGBA8, GL_RGBA, GL_UNSIGNED_BYTE, NULL, false);
    gl.GenFramebuffers(1, &g.target_frame);
    gl.BindFramebuffer(GL_FRAMEBUFFER, g.target_frame);
    gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, g.target.id, 0);
    return 1;
}

void bc_alert(const uint8_t *text, size_t len) {
    if (isatty(2)) return;
    char *words = text_of(text, len);
    SDL_ShowSimpleMessageBox(SDL_MESSAGEBOX_ERROR, "Bloodbeat cannot start", words, NULL);
    free(words);
}

void bc_size(Room *out) {
    int w = g.target.w, h = g.target.h;
    if (!g.target.id) {
        fit();
        SDL_GetWindowSizeInPixels(g.window, &w, &h);
    }
    *out = (Room){ w / g.scale, h / g.scale, g.scale, 0 };
}

void bc_aim(uint32_t on, float sense) {
    let_go();
    if (!on || !(SDL_GetWindowFlags(g.window) & SDL_WINDOW_INPUT_FOCUS)) return;
    g.aiming = true;
    SDL_HideCursor();
    SDL_StopTextInput(g.window);
    SDL_GetMouseState(&g.spot_x, &g.spot_y);
    g.spot_x *= reach();
    g.spot_y *= reach();
    if (!(SDL_GetWindowFlags(g.window) & SDL_WINDOW_MOUSE_FOCUS)) {
        Room room;
        bc_size(&room);
        g.spot_x = room.w * 0.5f;
        g.spot_y = room.h * 0.5f;
        put_pointer();
    }
    push((Touch){ bc_now(), g.spot_x, g.spot_y, MOVED, 0 });
    if (sense <= 0.0f) return;
    g.sense = sense;
    g.grabbed = SDL_SetWindowRelativeMouseMode(g.window, true);
}

void bc_veil(uint32_t on) {
    if (g.veiled == (on != 0)) return;
    g.veiled = on;
    if (g.aiming) return;
    if (on) SDL_HideCursor();
    else SDL_ShowCursor();
}

uint32_t bc_hovers(void) { return g.window && SDL_GetMouseFocus() == g.window; }

void bc_confine(uint32_t on) { SDL_SetWindowMouseGrab(g.window, on != 0); }

static void bring(char *path) {
    if (g.brought_len < BROUGHT) g.brought[g.brought_len++] = path;
    else SDL_free(path);
    g.flags |= TOUCHED;
}

static void SDLCALL chosen(void *ctx, const char *const *files, int filter) {
    for (; files && *files; files++) {
        SDL_Event e = { .user = { .type = g.picked, .data1 = SDL_strdup(*files) } };
        SDL_PushEvent(&e);
    }
}

void bc_pick(uint32_t folder) {
    static const SDL_DialogFileFilter kinds[] = { { "Maps, skins and replays, songs and pictures", "osz;osk;osr;mp3;ogg;wav;jpg;jpeg;png" } };
    if (!g.picked) g.picked = SDL_RegisterEvents(1);
    if (folder) {
        SDL_ShowOpenFolderDialog(chosen, NULL, g.window, NULL, false);
        return;
    }
    SDL_ShowOpenFileDialog(chosen, NULL, g.window, kinds, 1, NULL, true);
}

void bc_visit(const uint8_t *url, size_t len) {
    char *page = text_of(url, len);
    if (!SDL_OpenURL(page)) fprintf(stderr, "%s\n", SDL_GetError());
    free(page);
}

void bc_copy(const uint8_t *text, size_t len) {
    char *copy = text_of(text, len);
    SDL_SetClipboardText(copy);
    free(copy);
}

static void type_out(const char *text, double at) {
    for (int left = PASTED; left > 0 && *text; left--) {
        uint32_t c = SDL_StepUTF8(&text, NULL);
        if (c >= 32 && c != 127 && c < 0xD800) push((Touch){ at, 0, 0, TYPED, c });
    }
}

static void take(const SDL_Event *e) {
    double now = bc_now();
    Touch t = { .at = e->common.timestamp * 1e-9 };
    if (t.at > now || (g.aiming && t.at < now - STALE)) t.at = now;
    switch (e->type) {
        case SDL_EVENT_QUIT:
        case SDL_EVENT_WINDOW_CLOSE_REQUESTED:
            g.flags |= CLOSED;
            break;
        case SDL_EVENT_WINDOW_FOCUS_LOST:
            let_go();
            t.kind = LOST;
            push(t);
            break;
        case SDL_EVENT_WINDOW_FOCUS_GAINED:
            t.kind = GAINED;
            push(t);
            break;
        case SDL_EVENT_DROP_FILE:
            bring(SDL_strdup(e->drop.data));
            break;
        case SDL_EVENT_KEY_DOWN:
        case SDL_EVENT_KEY_UP:
            t.kind = e->key.down ? PRESSED : RELEASED;
            t.code = key_code(e->key.scancode);
            t.x = (float)((e->key.mod & SDL_KMOD_ALT ? 1 : 0) | (e->key.mod & SDL_KMOD_CTRL ? 2 : 0) | (e->key.mod & SDL_KMOD_SHIFT ? 4 : 0));
            g.quiet = e->key.down && e->key.repeat && t.code != BACKSPACE && (t.code < LEFT_ARROW || t.code >= UNNAMED);
            if (g.quiet) break;
            if (e->key.scancode == SDL_SCANCODE_F11 || (e->key.scancode == SDL_SCANCODE_RETURN && (e->key.mod & SDL_KMOD_ALT))) {
                if (e->key.down) SDL_SetWindowFullscreen(g.window, !(SDL_GetWindowFlags(g.window) & SDL_WINDOW_FULLSCREEN));
                break;
            }
            if (e->key.scancode == SDL_SCANCODE_V && (e->key.mod & SDL_KMOD_CTRL)) {
                char *text = e->key.down ? SDL_GetClipboardText() : NULL;
                if (text) type_out(text, t.at);
                SDL_free(text);
                break;
            }
            push(t);
            break;
        case SDL_EVENT_TEXT_INPUT:
            if (!g.quiet) type_out(e->text.text, t.at);
            break;
        case SDL_EVENT_MOUSE_MOTION:
        case SDL_EVENT_MOUSE_BUTTON_DOWN:
        case SDL_EVENT_MOUSE_BUTTON_UP: {
            bool moved = e->type == SDL_EVENT_MOUSE_MOTION;
#ifdef _WIN32
            if (!g.grabbed) t.at = now;
#endif
            if (!g.grabbed) {
                g.spot_x = (moved ? e->motion.x : e->button.x) * reach();
                g.spot_y = (moved ? e->motion.y : e->button.y) * reach();
            } else if (moved) {
                Room room;
                bc_size(&room);
                g.spot_x = MAX(0.0f, MIN(room.w, g.spot_x + e->motion.xrel * reach() * g.sense));
                g.spot_y = MAX(0.0f, MIN(room.h, g.spot_y + e->motion.yrel * reach() * g.sense));
            }
            t.x = g.spot_x;
            t.y = g.spot_y;
            t.kind = moved ? MOVED : e->button.down ? PRESSED : RELEASED;
            if (!moved) t.code = e->button.button == SDL_BUTTON_LEFT ? MOUSE_LEFT : e->button.button == SDL_BUTTON_RIGHT ? MOUSE_RIGHT : MOUSE_LEFT + e->button.button - (e->button.button > SDL_BUTTON_RIGHT);
            push(t);
            break;
        }
        case SDL_EVENT_MOUSE_WHEEL:
            t.kind = SCROLLED;
            t.x = -e->wheel.x * 72.0f;
            t.code = (uint32_t)(e->wheel.y != SDL_roundf(e->wheel.y)) | (SDL_GetModState() & SDL_KMOD_ALT ? 2u : 0u);
            t.y = e->wheel.y * 72.0f;
            push(t);
            break;
        default:
            if (e->type == g.picked) bring(e->user.data1);
            break;
    }
}

static void nap(double left) {
    static double late = 0.0001;
    if (left <= late) {
        SDL_CPUPauseInstruction();
        return;
    }
    double from = bc_now(), rest = left - late;
    SDL_DelayNS((Uint64)(rest * 1e9));
    late = MAX(late * 0.99, bc_now() - from - rest);
}

uint32_t bc_wait(void) {
    static double step;
    while (!g.flags) {
        SDL_Event e;
        double left = g.next - bc_now();
        if (left <= 0.0) {
            step = (g.sync == 1 ? 0.9 : 1.0) / bc_hertz();
            g.next = MAX(g.next + step, bc_now());
            g.due = bc_now() + 1.0 / refresh();
            g.flags |= TICKED;
        } else if (left < 0.001) {
            if (step < 0.002) nap(left); else SDL_DelayNS((Uint64)(left * 1e9));
        } else if (SDL_WaitEventTimeout(&e, (Sint32)(left * 1e3))) {
            take(&e);
        }
        while (SDL_PollEvent(&e)) take(&e);
    }
    uint32_t flags = g.flags;
    g.flags = 0;
    return flags;
}

uint32_t bc_event(Touch *out) {
    if (g.head == g.tail) return 0;
    *out = g.touches[g.tail];
    g.tail = (g.tail + 1) % RING;
    if (out->kind == PRESSED && g.tap == 0.0) g.tap = out->at;
    return 1;
}

double bc_due(void) { return g.due; }

static void drop_haze(Image *levels) {
    for (int i = 0; i < HAZES; i++) free(levels[i].bits);
}

static void drop_was(void) {
    if (g.was.id != g.now.id) {
        forget(g.was);
        if (g.was_soft.id != g.was.id) forget(g.was_soft);
    }
    g.was = g.now;
    g.was_soft = g.now_soft;
}

static void hang_cover(Image sharp, const Image *soft) {
    drop_was();
    g.now = upload(sharp, true);
    g.now_soft = upload_haze(soft);
    g.cover_at = g.target.id ? -1.0 : bc_now();
}

static void take_cover(void) {
    SDL_LockMutex(g.cover_lock);
    Image sharp = g.cover_sharp, soft[HAZES];
    memcpy(soft, g.cover_soft, sizeof soft);
    g.cover_sharp = (Image){ 0 };
    memset(g.cover_soft, 0, sizeof g.cover_soft);
    SDL_UnlockMutex(g.cover_lock);
    if (sharp.bits) hang_cover(sharp, soft);
    free(sharp.bits);
    drop_haze(soft);
}

static uint32_t shown_in(const Inst *i) { return i->kind == PICTURE || i->kind == RIBBON ? (uint32_t)i->q : i->kind == BODY && i->p[2] > 0.0f ? (uint32_t)i->p[3] : i->kind == THUMB ? PICTURES + (uint32_t)i->q : UINT32_MAX; }

static GLuint picture_of(uint32_t shown) { return shown < g.pictures_len ? g.pictures[shown].id : shown >= PICTURES && shown < PICTURES + THUMBS ? t.all[shown - PICTURES].skin.id : 0; }

static void read_clocks(void) {
    while (g.clock_tail != g.clock_head) {
        GLuint64 ready = 0, ns = 0;
        gl.GetQueryObjectui64v(g.clocks[g.clock_tail % CLOCKS], GL_QUERY_RESULT_AVAILABLE, &ready);
        if (!ready) break;
        gl.GetQueryObjectui64v(g.clocks[g.clock_tail % CLOCKS], GL_QUERY_RESULT, &ns);
        g.gpu_sum += ns * 1e-6;
        g.report.frames++;
        g.clock_tail++;
    }
}

static void point_at(size_t first) {
    const uint8_t *from = (const uint8_t *)(first * sizeof(Inst));
    gl.VertexAttribPointer(0, 4, GL_FLOAT, GL_FALSE, sizeof(Inst), from);
    gl.VertexAttribPointer(1, 4, GL_FLOAT, GL_FALSE, sizeof(Inst), from + 16);
    gl.VertexAttribIPointer(2, 3, GL_UNSIGNED_INT, sizeof(Inst), from + 32);
    gl.VertexAttribPointer(3, 4, GL_FLOAT, GL_FALSE, sizeof(Inst), from + 44);
    gl.VertexAttribPointer(4, 2, GL_FLOAT, GL_FALSE, sizeof(Inst), from + 60);
}

static void bind(uint32_t unit, GLuint id) {
    gl.ActiveTexture(GL_TEXTURE0 + unit);
    gl.BindTexture(GL_TEXTURE_2D, id);
}

static void wipe_mask(const Inst *body, int h) {
    int x = (int)floorf(body->x * g.scale) - 2, y = (int)floorf(body->y * g.scale) - 2, wide = (int)ceilf(body->w * g.scale) + 5, tall = (int)ceilf(body->h * g.scale) + 5;
    gl.BindFramebuffer(GL_FRAMEBUFFER, g.mask_frame);
    gl.Enable(GL_SCISSOR_TEST);
    gl.Scissor(x, h - y - tall, wide, tall);
    gl.Clear(GL_COLOR_BUFFER_BIT);
    gl.Disable(GL_SCISSOR_TEST);
}

static SDL_Surface *read_back(GLuint from, int w, int h) {
    SDL_Surface *picture = SDL_CreateSurface(w, h, SDL_PIXELFORMAT_RGBX32);
    if (!picture) return NULL;
    gl.BindFramebuffer(GL_FRAMEBUFFER, from);
    gl.PixelStorei(GL_PACK_ALIGNMENT, 4);
    gl.ReadPixels(0, 0, w, h, GL_RGBA, GL_UNSIGNED_BYTE, picture->pixels);
    return picture;
}

typedef struct { SDL_Surface *picture; char *path; } Snap;

static void pour(void *file, void *bytes, int size) { SDL_WriteIO(file, bytes, (size_t)size); }

static bool save_picture(SDL_Surface *s, const char *path) {
    size_t n = strlen(path);
    if (n < 4 || strcmp(path + n - 4, ".jpg")) return SDL_SavePNG(s, path);
    SDL_IOStream *file = SDL_IOFromFile(path, "wb");
    if (!file) return false;
    bool ok = stbi_write_jpg_to_func(pour, file, s->w, s->h, 4, s->pixels, 92) != 0 && SDL_GetIOStatus(file) != SDL_IO_STATUS_ERROR;
    return SDL_CloseIO(file) && ok;
}

static int save_still(void *job) {
    Snap *s = job;
    bool ok = SDL_FlipSurface(s->picture, SDL_FLIP_VERTICAL) && save_picture(s->picture, s->path);
    SDL_DestroySurface(s->picture);
    free(s->path);
    free(s);
    atomic_store(&g.stilled, ok ? 1 : 2);
    return 0;
}

static void take_still(int w, int h) {
    Snap *s = malloc(sizeof *s);
    *s = (Snap){ read_back(0, w, h), g.still };
    g.still = NULL;
    SDL_Thread *worker = s->picture ? SDL_CreateThread(save_still, "still", s) : NULL;
    if (worker) {
        SDL_DetachThread(worker);
        return;
    }
    SDL_DestroySurface(s->picture);
    free(s->path);
    free(s);
    atomic_store(&g.stilled, 2);
}

void bc_draw(const Inst *items, size_t n, uint32_t clear) {
    double began = bc_now();
    int w = g.target.w, h = g.target.h;
    t.frame++;
    if (!g.target.id) SDL_GetWindowSizeInPixels(g.window, &w, &h);
    if (w == 0 || h == 0) return;
    if (g.fence) {
        gl.ClientWaitSync(g.fence, GL_SYNC_FLUSH_COMMANDS_BIT, 100000000);
        gl.DeleteSync(g.fence);
        g.fence = NULL;
    }
    gl.ActiveTexture(GL_TEXTURE0 + 5);
    take_cover();
    read_clocks();
    if (g.mask.w != w || g.mask.h != h) {
        forget(g.mask);
        g.mask = texture(w, h, GL_R16F, GL_RED, GL_FLOAT, NULL, false);
        gl.BindFramebuffer(GL_FRAMEBUFFER, g.mask_frame);
        gl.FramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, g.mask.id, 0);
        gl.ClearColor(0.0f, 0.0f, 0.0f, 0.0f);
        gl.Clear(GL_COLOR_BUFFER_BIT);
    }
    double age = bc_now() - g.cover_at;
    if (age > 0.4) drop_was();
    bool timed = g.clock_head - g.clock_tail < CLOCKS;
    if (timed) gl.BeginQuery(GL_TIME_ELAPSED, g.clocks[g.clock_head % CLOCKS]);
    gl.BufferData(GL_ARRAY_BUFFER, (GLsizeiptr)(n * sizeof(Inst)), items, GL_STREAM_DRAW);
    gl.Viewport(0, 0, w, h);
    gl.Enable(GL_BLEND);
    gl.BindFramebuffer(GL_FRAMEBUFFER, g.target_frame);
    gl.ClearColor(((clear >> 16) & 255) / 255.0f, ((clear >> 8) & 255) / 255.0f, (clear & 255) / 255.0f, 1.0f);
    gl.Clear(GL_COLOR_BUFFER_BIT);
    gl.ClearColor(0.0f, 0.0f, 0.0f, 0.0f);
    for (size_t i = 0; i < 3 + SDL_arraysize(LONE); i++) {
        const Program *one = i < 3 ? (const Program *[]){ &g.paint, &g.carve, &g.settle }[i] : &g.alone[LONE[i - 3]];
        gl.UseProgram(one->id);
        gl.Uniform2f(one->size, w / g.scale, h / g.scale);
        gl.Uniform1f(one->scale, g.scale);
        gl.Uniform1f(one->fade, (float)MIN(1.0, age / 0.4));
        gl.Uniform2f(one->now, (float)g.now.w, (float)g.now.h);
        gl.Uniform2f(one->was, (float)g.was.w, (float)g.was.h);
        gl.Uniform2f(one->film, (float)g.film.w, (float)g.film.h);
    }
    bind(7, g.film.id);
    GLuint bound[] = { g.atlas.id, g.now.id, g.now_soft.id, g.was.id, g.was_soft.id, g.now.id };
    for (uint32_t i = 0; i < 6; i++) bind(i, bound[i]);
    for (size_t i = 0; i < n;) {
        uint32_t kind = items[i].kind, shown = shown_in(&items[i]);
        const Program *way = program_of(&items[i], w / g.scale * h / g.scale);
        size_t j = i + 1;
        for (; kind != BODY && j < n && program_of(&items[j], w / g.scale * h / g.scale) == way; j++) {
            uint32_t other = shown_in(&items[j]);
            if (other == UINT32_MAX) continue;
            if (shown == UINT32_MAX) shown = other;
            if (other != shown) break;
        }
        GLuint picture = picture_of(shown);
        if (picture) bind(5, picture);
        if (kind == CAPSULE) {
            bind(6, 0);
            gl.BindFramebuffer(GL_FRAMEBUFFER, g.mask_frame);
            gl.BlendEquation(GL_MAX);
            gl.BlendFunc(GL_ONE, GL_ONE);
        } else {
            if (kind == BODY) bind(6, g.mask.id);
            gl.BindFramebuffer(GL_FRAMEBUFFER, g.target_frame);
            gl.BlendEquation(GL_FUNC_ADD);
            gl.BlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
        }
        gl.UseProgram(way->id);
        point_at(i);
        gl.DrawArraysInstanced(GL_TRIANGLE_STRIP, 0, 4, (GLsizei)(j - i));
        if (kind == BODY) wipe_mask(&items[i], h);
        i = j;
    }
    if (timed) {
        gl.EndQuery(GL_TIME_ELAPSED);
        g.clock_head++;
    }
    if (g.target.id) return;
    if (g.still) take_still(w, h);
    SDL_GL_SwapWindow(g.window);
    g.fence = gl.FenceSync(GL_SYNC_GPU_COMMANDS_COMPLETE, 0);
    double done = bc_now();
    g.lead_sum += (done - began) * 1e3;
    g.report.photons += g.tap > 0.0;
    if (g.tap > 0.0) g.photons[(g.report.photons - 1) % TAPS] = (done - g.tap) * 1e3;
    g.tap = 0.0;
}

static Image open_image(const char *path) {
    size_t len = 0;
    void *file = SDL_LoadFile(path, &len);
    int kinds;
    Image out = { 0 };
    out.bits = file ? stbi_load_from_memory(file, (int)len, &out.w, &out.h, &kinds, 4) : NULL;
    SDL_free(file);
    for (size_t i = 0; out.bits && i < (size_t)out.w * out.h * 4; i += 4) for (int k = 0; k < 3; k++) out.bits[i + k] = (uint8_t)((out.bits[i + k] * out.bits[i + 3] + 127) / 255);
    return out;
}

static Image shrink_to(Image from, int w, int h) {
    Image out = { NULL, w, h };
    out.bits = malloc((size_t)out.w * out.h * 4);
    for (int y = 0; y < out.h; y++) {
        int top = (int)((int64_t)y * from.h / out.h), low = MAX(top + 1, (int)((int64_t)(y + 1) * from.h / out.h));
        for (int x = 0; x < out.w; x++) {
            int left = (int)((int64_t)x * from.w / out.w), right = MAX(left + 1, (int)((int64_t)(x + 1) * from.w / out.w));
            uint32_t sum[4] = { 0 }, count = (uint32_t)((low - top) * (right - left));
            for (int v = top; v < low; v++) for (int u = left; u < right; u++) for (int c = 0; c < 4; c++) sum[c] += from.bits[((size_t)v * from.w + u) * 4 + c];
            for (int c = 0; c < 4; c++) out.bits[((size_t)y * out.w + x) * 4 + c] = (uint8_t)((sum[c] + count / 2) / count);
        }
    }
    return out;
}

static Image shrink(Image from, int most) {
    double k = MIN(1.0, (double)most / MAX(from.w, from.h));
    return shrink_to(from, MAX(1, (int)lround(from.w * k)), MAX(1, (int)lround(from.h * k)));
}

static void soften(Image image, float sigma) {
    int far = (int)ceilf(sigma * 3.0f), longest = MAX(image.w, image.h);
    float *k = malloc((size_t)(far * 2 + 1) * 4), *line = malloc((size_t)longest * 16), sum = 0.0f;
    for (int i = -far; i <= far; i++) sum += k[i + far] = expf(-0.5f * i * i / (sigma * sigma));
    for (int turn = 0; turn < 2; turn++) {
        int len = turn ? image.h : image.w, lines = turn ? image.w : image.h;
        size_t step = turn ? (size_t)image.w * 4 : 4, next = turn ? 4 : (size_t)image.w * 4;
        for (int l = 0; l < lines; l++) {
            uint8_t *row = image.bits + l * next;
            for (int i = 0; i < len; i++) {
                float c[4] = { 0 };
                for (int j = -far; j <= far; j++) {
                    const uint8_t *s = row + (size_t)MAX(0, MIN(len - 1, i + j)) * step;
                    for (int v = 0; v < 4; v++) c[v] += s[v] * k[j + far];
                }
                memcpy(line + i * 4, c, sizeof c);
            }
            for (int i = 0; i < len; i++) for (int v = 0; v < 4; v++) row[i * step + v] = (uint8_t)(line[i * 4 + v] / sum + 0.5f);
        }
    }
    free(k);
    free(line);
}

static void haze(Image from, Image *levels) {
    memset(levels, 0, sizeof(Image) * HAZES);
    for (int i = 0; i < HAZES; i++) {
        levels[i] = i ? shrink_to(levels[i - 1], MAX(1, levels[0].w >> i), MAX(1, levels[0].h >> i)) : shrink(from, 1280);
        soften(levels[i], i ? HAZE * 0.866f : HAZE);
        if (levels[i].w == 1 && levels[i].h == 1) break;
    }
}

typedef struct { char *path; uint32_t want; } Errand;

static Image dusk(void) {
    Image out = { malloc(DUSK_W * DUSK_H * 4), DUSK_W, DUSK_H };
    for (int i = 0; out.bits && i < DUSK_W * DUSK_H; i++) {
        float k = (float)(i / DUSK_W) / (DUSK_H - 1);
        uint8_t tone[4] = { (uint8_t)(0x3A - 0x28 * k + 0.5f), (uint8_t)(0x16 - 0x0F * k + 0.5f), (uint8_t)(0x20 - 0x15 * k + 0.5f), 255 };
        memcpy(out.bits + i * 4, tone, 4);
    }
    return out;
}

static int SDLCALL load_cover(void *ctx) {
    Errand *job = ctx;
    Image whole = *job->path ? open_image(job->path) : (Image){ 0 };
    if (!whole.bits) whole = dusk();
    if (whole.bits) {
        Image sharp = shrink(whole, 1920), soft[HAZES];
        haze(whole, soft);
        free(whole.bits);
        SDL_LockMutex(g.cover_lock);
        if (job->want == g.cover_want) {
            Image old = g.cover_sharp, dim[HAZES];
            memcpy(dim, g.cover_soft, sizeof dim);
            memcpy(g.cover_soft, soft, sizeof soft);
            memcpy(soft, dim, sizeof dim);
            g.cover_sharp = sharp;
            sharp = old;
        }
        SDL_UnlockMutex(g.cover_lock);
        free(sharp.bits);
        drop_haze(soft);
    }
    free(job->path);
    free(job);
    return 0;
}

void bc_cover(const uint8_t *path, size_t len) {
    Errand *job = malloc(sizeof *job);
    *job = (Errand){ text_of(path, len), ++g.cover_want };
    SDL_Thread *worker = g.target.id ? NULL : SDL_CreateThread(load_cover, "cover", job);
    if (worker) SDL_DetachThread(worker);
    else load_cover(job);
}

static void read_thumb(Thumb *one, char *path) {
    Image whole = open_image(path), small = { 0 };
    if (whole.bits) small = shrink(whole, THUMB_SIDE);
    free(whole.bits);
    free(path);
    SDL_LockMutex(t.lock);
    one->bits = small;
    one->state = small.bits ? READ : BROKEN;
    SDL_UnlockMutex(t.lock);
}

static int SDLCALL read_thumbs(void *ctx) {
    for (;;) {
        SDL_WaitSemaphore(t.work);
        SDL_LockMutex(t.lock);
        Thumb *best = NULL;
        for (int i = 0; i < THUMBS; i++) if (t.all[i].state == WANTED && (!best || t.all[i].used > best->used)) best = &t.all[i];
        char *path = best ? SDL_strdup(best->path) : NULL;
        if (best) best->state = BUSY;
        SDL_UnlockMutex(t.lock);
        if (best) read_thumb(best, path);
    }
    return 0;
}

uint32_t bc_thumb(const uint8_t *path, size_t len, Room *out) {
    if (!t.lock) {
        t.lock = SDL_CreateMutex();
        t.work = SDL_CreateSemaphore(0);
        if (!g.target.id) SDL_DetachThread(SDL_CreateThread(read_thumbs, "thumbs", NULL));
    }
    SDL_LockMutex(t.lock);
    Thumb *one = NULL, *spare = NULL;
    for (int i = 0; i < THUMBS && !one; i++) {
        Thumb *it = &t.all[i];
        if (it->path && strlen(it->path) == len && !memcmp(it->path, path, len)) one = it;
        else if (it->state != BUSY && (it->state == EMPTY || it->used + 2 < t.frame) && (!spare || it->used < spare->used)) spare = it;
    }
    bool fresh = !one && spare;
    if (fresh) {
        one = spare;
        forget(one->skin);
        free(one->bits.bits);
        free(one->path);
        *one = (Thumb){ .path = text_of(path, len), .state = g.target.id ? BUSY : WANTED };
    }
    if (one) one->used = t.frame;
    SDL_UnlockMutex(t.lock);
    if (!one) return THUMBS;
    if (fresh && g.target.id) read_thumb(one, SDL_strdup(one->path));
    else if (fresh) SDL_SignalSemaphore(t.work);
    SDL_LockMutex(t.lock);
    if (one->state == READ) {
        gl.ActiveTexture(GL_TEXTURE0 + 5);
        one->skin = upload(one->bits, true);
        free(one->bits.bits);
        one->bits.bits = NULL;
        one->at = g.target.id ? -1.0 : bc_now();
        one->state = SHOWN;
    }
    bool shown = one->state == SHOWN;
    SDL_UnlockMutex(t.lock);
    if (!shown) return THUMBS;
    *out = (Room){ (float)one->skin.w, (float)one->skin.h, 1, (float)MIN(10.0, bc_now() - one->at) };
    return (uint32_t)(one - t.all);
}

static void hang_film(const uint8_t *bits, int w, int h) {
    gl.ActiveTexture(GL_TEXTURE0 + 5);
    if (g.film.w != w || g.film.h != h) {
        forget(g.film);
        g.film = texture(w, h, GL_RGBA8, GL_BGRA, GL_UNSIGNED_BYTE, bits, false);
        return;
    }
    gl.BindTexture(GL_TEXTURE_2D, g.film.id);
    gl.TexSubImage2D(GL_TEXTURE_2D, 0, 0, 0, w, h, GL_BGRA, GL_UNSIGNED_BYTE, bits);
}

void bc_film_open(const uint8_t *path, size_t len) { film_open(text_of(path, len)); }

float bc_film(double at) { return film_at(at, g.target.id != 0, hang_film); }

uint64_t bc_dropped(uint8_t *out, size_t len) {
    if (!g.brought_len) return 0;
    char *path = g.brought[0];
    memmove(g.brought, g.brought + 1, --g.brought_len * sizeof *g.brought);
    size_t n = strlen(path);
    if (n <= len) memcpy(out, path, n);
    SDL_free(path);
    return n <= len ? n : 0;
}

uint64_t bc_stable(uint8_t *out, size_t len) {
#ifdef _WIN32
    static const wchar_t *const KINDS[] = { L"osustable.File.osz\\shell\\open\\command", L"osu!\\shell\\open\\command" };
    for (int i = 0; i < 2; i++) {
        wchar_t told[1024];
        DWORD size = sizeof told;
        if (RegGetValueW(HKEY_CLASSES_ROOT, KINDS[i], NULL, RRF_RT_REG_SZ, NULL, told, &size) != ERROR_SUCCESS || told[0] != L'"') continue;
        wchar_t *end = wcschr(told + 1, L'"');
        while (end && end > told + 1 && end[-1] != L'\\') end--;
        if (!end || end <= told + 2) continue;
        int n = WideCharToMultiByte(CP_UTF8, 0, told + 1, (int)(end - told - 2), (char *)out, (int)len, NULL, NULL);
        if (n > 0) return (uint64_t)n;
    }
#endif
    (void)out;
    (void)len;
    return 0;
}

static Image read_picture(const char *path, uint32_t most, Room *out) {
    Image image = open_image(path);
    if (!image.bits) return image;
    *out = (Room){ (float)image.w, (float)image.h, 1, 0 };
    int side = MIN(TALLEST, g.tallest);
    if ((uint32_t)MAX(image.w, image.h) <= most && MAX(image.w, image.h) <= side) return image;
    Image small = (uint32_t)MAX(image.w, image.h) > most ? shrink(image, (int)most) : shrink_to(image, MIN(image.w, side), MIN(image.h, side));
    free(image.bits);
    return small;
}

static Texture hang_picture(Image image) {
    gl.ActiveTexture(GL_TEXTURE0 + 5);
    Texture skin = upload(image, true);
    free(image.bits);
    return skin;
}

static void read_page(Page *job) {
    SDL_LockMutex(r.lock);
    bool wanted = job->turn == r.turn;
    SDL_UnlockMutex(r.lock);
    Room size = { 0 };
    Image image = { 0 };
    if (wanted) image = read_picture(job->path, job->most, &size);
    SDL_LockMutex(r.lock);
    if (job->turn == r.turn) {
        r.bits[job->spot] = image;
        r.sizes[job->spot] = size;
        r.hung[job->spot] = image.bits ? DRY : TORN;
        image.bits = NULL;
    }
    SDL_UnlockMutex(r.lock);
    free(image.bits);
    free(job->path);
    free(job);
}

static int SDLCALL read_pages(void *ctx) {
    for (;;) {
        SDL_WaitSemaphore(r.work);
        SDL_LockMutex(r.lock);
        Page *job = r.first;
        r.first = job->next;
        if (!r.first) r.last = NULL;
        SDL_UnlockMutex(r.lock);
        read_page(job);
    }
    return 0;
}

uint32_t bc_picture_later(const uint8_t *path, size_t len, uint32_t most) {
    if (g.pictures_len == PICTURES) return PICTURES;
    if (!r.lock) {
        r.lock = SDL_CreateMutex();
        r.work = SDL_CreateSemaphore(0);
        int readers = g.target.id ? 0 : SDL_clamp(SDL_GetNumLogicalCPUCores() - 1, 1, READERS);
        for (int i = 0; i < readers; i++) SDL_DetachThread(SDL_CreateThread(read_pages, "pictures", NULL));
    }
    Page *job = malloc(sizeof *job);
    *job = (Page){ NULL, text_of(path, len), g.pictures_len, r.turn, most };
    g.pictures[g.pictures_len] = (Texture){ 0 };
    r.hung[g.pictures_len] = HANGS;
    if (g.target.id) {
        read_page(job);
        return g.pictures_len++;
    }
    SDL_LockMutex(r.lock);
    if (r.last) r.last->next = job;
    else r.first = job;
    r.last = job;
    SDL_UnlockMutex(r.lock);
    SDL_SignalSemaphore(r.work);
    return g.pictures_len++;
}

uint32_t bc_picture_ready(uint32_t i, Room *out) {
    SDL_LockMutex(r.lock);
    uint32_t hung = r.hung[i];
    Image image = r.bits[i];
    *out = r.sizes[i];
    if (hung == DRY) {
        r.bits[i] = (Image){ 0 };
        r.hung[i] = HUNG;
    }
    SDL_UnlockMutex(r.lock);
    if (hung != DRY) return hung;
    g.pictures[i] = hang_picture(image);
    return HUNG;
}

uint32_t bc_picture_wait(uint32_t i, Room *out) {
    uint32_t hung;
    while ((hung = bc_picture_ready(i, out)) == HANGS) SDL_DelayNS(100000);
    return hung;
}

void bc_pictures_cut(uint32_t from) {
    SDL_LockMutex(r.lock);
    for (uint32_t i = from; i < g.pictures_len; i++) {
        forget(g.pictures[i]);
        free(r.bits[i].bits);
        r.bits[i] = (Image){ 0 };
    }
    g.pictures_len = MIN(from, g.pictures_len);
    r.turn++;
    SDL_UnlockMutex(r.lock);
}

void bc_pictures_clear(void) { bc_pictures_cut(0); }

uint32_t bc_pictures_count(void) { return g.pictures_len; }

static Face *face(const char *path, int index) {
    for (uint32_t i = 0; i < g.faces_len; i++) if (g.faces[i].index == index && !strcmp(g.faces[i].path, path)) return &g.faces[i];
    if (g.faces_len == FACES) return NULL;
    Face *f = &g.faces[g.faces_len++];
    *f = (Face){ .path = SDL_strdup(path), .index = index };
    const uint8_t *file = SDL_LoadFile(path, NULL);
    int at = file ? stbtt_GetFontOffsetForIndex(file, index) : -1;
    f->ok = at >= 0 && stbtt_InitFont(&f->info, file, at);
    return f;
}

#ifdef _WIN32
static Face *spare_face(uint32_t code) {
    static const char *const names[] = { "segoeui.ttf", "YuGothM.ttc", "msgothic.ttc", "msyh.ttc", "malgun.ttf", "msjh.ttc", "seguisym.ttf", "LeelawUI.ttf", "Nirmala.ttc", "Nirmala.ttf" };
    const char *root = SDL_getenv("WINDIR");
    for (size_t i = 0; i < sizeof names / sizeof *names; i++) {
        char path[512];
        SDL_snprintf(path, sizeof path, "%s\\Fonts\\%s", root ? root : "C:\\Windows", names[i]);
        Face *f = face(path, 0);
        if (f && f->ok && stbtt_FindGlyphIndex(&f->info, (int)code)) return f;
    }
    return NULL;
}
#else
static Face *spare_face(uint32_t code) {
    static struct {
        void *(*config)(void), *(*pattern)(void), *(*set)(void), *(*match)(void *, void *, int *);
        int (*add)(void *, uint32_t), (*put)(void *, const char *, const void *), (*tune)(void *, void *, int), (*text)(void *, const char *, int, uint8_t **), (*number)(void *, const char *, int, int *);
        void (*finish)(void *), (*drop)(void *), (*drop_set)(void *);
        void *all;
        bool tried;
    } fc;
    if (!fc.tried) {
        fc.tried = true;
        SDL_SharedObject *lib = SDL_LoadObject("libfontconfig.so.1");
        if (!lib) return NULL;
        struct { void *to; const char *name; } wants[] = {
            { &fc.config, "FcInitLoadConfigAndFonts" }, { &fc.pattern, "FcPatternCreate" }, { &fc.set, "FcCharSetCreate" }, { &fc.match, "FcFontMatch" }, { &fc.add, "FcCharSetAddChar" },
            { &fc.put, "FcPatternAddCharSet" }, { &fc.tune, "FcConfigSubstitute" }, { &fc.text, "FcPatternGetString" }, { &fc.number, "FcPatternGetInteger" }, { &fc.finish, "FcDefaultSubstitute" },
            { &fc.drop, "FcPatternDestroy" }, { &fc.drop_set, "FcCharSetDestroy" },
        };
        for (size_t i = 0; i < sizeof wants / sizeof *wants; i++) {
            SDL_FunctionPointer call = SDL_LoadFunction(lib, wants[i].name);
            if (!call) return NULL;
            memcpy(wants[i].to, &call, sizeof call);
        }
        fc.all = fc.config();
    }
    if (!fc.all) return NULL;
    void *want = fc.pattern(), *set = fc.set();
    fc.add(set, code);
    fc.put(want, "charset", set);
    fc.tune(fc.all, want, 0);
    fc.finish(want);
    int result = 0, index = 0;
    void *found = fc.match(fc.all, want, &result);
    uint8_t *path = NULL;
    Face *f = NULL;
    if (found && fc.text(found, "file", 0, &path) == 0) {
        fc.number(found, "index", 0, &index);
        f = face((const char *)path, index & 0xFFFF);
        if (f && (!f->ok || !stbtt_FindGlyphIndex(&f->info, (int)code))) f = NULL;
    }
    if (found) fc.drop(found);
    fc.drop_set(set);
    fc.drop(want);
    return f;
}
#endif

static const stbtt_fontinfo *font_for(uint32_t code, uint32_t weight) {
    static stbtt_fontinfo own[4];
    static bool open;
    if (!open) {
        const uint8_t *files[] = { REGULAR, SEMIBOLD, HEAVY, ICONS };
        for (int i = 0; i < 4; i++) stbtt_InitFont(&own[i], files[i], 0);
        open = true;
    }
    const stbtt_fontinfo *first = &own[MIN(weight, 3)];
    if (stbtt_FindGlyphIndex(first, (int)code)) return first;
    Face *spare = spare_face(code);
    return spare ? &spare->info : first;
}

static Slot carve_glyph(uint32_t code, uint32_t weight, float px) {
    const stbtt_fontinfo *font = font_for(code, weight);
    float k = stbtt_ScaleForMappingEmToPixels(font, px);
    int glyph = stbtt_FindGlyphIndex(font, (int)code), step, bearing, x0, y0, x1, y1, shift = 0;
    stbtt_GetGlyphHMetrics(font, glyph, &step, &bearing);
    if (code >= '0' && code <= '9') {
        int widest = 0;
        for (int d = '0'; d <= '9'; d++) {
            int wide;
            stbtt_GetCodepointHMetrics(font, d, &wide, &bearing);
            widest = MAX(widest, wide);
        }
        shift = (widest - step) / 2;
        step = widest;
    }
    stbtt_GetGlyphBitmapBoxSubpixel(font, glyph, k, k, shift * k, 0, &x0, &y0, &x1, &y1);
    float tight = weight < 2 ? 0.185f * expf(-0.1745f * px / g.scale) - 0.0223f : 0.0f;
    Slot out = { .step = (step * k + MIN(0.0f, tight) * px) / g.scale };
    int w = x1 - x0 + 2, h = y1 - y0 + 2;
    if (x1 <= x0 || y1 <= y0 || w >= ATLAS / 2 || h >= ATLAS / 2) return out;
    if (g.pen_x + (uint32_t)w + 1 > ATLAS) {
        g.pen_x = 1;
        g.pen_y += g.shelf + 1;
        g.shelf = 0;
    }
    if (g.pen_y + (uint32_t)h + 1 > ATLAS) clear_atlas();
    uint8_t *bits = calloc((size_t)w, (size_t)h);
    stbtt_MakeGlyphBitmapSubpixel(font, bits + w + 1, w - 2, h - 2, w, k, k, shift * k, 0, glyph);
    if (g.atlas.id) {
        gl.ActiveTexture(GL_TEXTURE0);
        gl.BindTexture(GL_TEXTURE_2D, g.atlas.id);
        gl.TexSubImage2D(GL_TEXTURE_2D, 0, (GLint)g.pen_x, (GLint)g.pen_y, w, h, GL_RED, GL_UNSIGNED_BYTE, bits);
    }
    free(bits);
    out = (Slot){ (float)g.pen_x, (float)g.pen_y, (float)w, (float)h, (x0 - 1) / g.scale, (y0 - 1) / g.scale, out.step, 0 };
    g.pen_x += (uint32_t)w + 1;
    g.shelf = MAX(g.shelf, (uint32_t)h);
    return out;
}

void bc_glyph(uint32_t code, uint32_t weight, float size, Slot *out) {
    float px = roundf(size * g.scale * 2.0f) / 2.0f;
    uint64_t key = ((uint64_t)code << 24) | ((uint64_t)(px * 2.0f) << 4) | (weight << 1) | 1;
    if (g.kept_len > SLOTS / 2) clear_atlas();
    uint64_t at = (key * 0x9E3779B97F4A7C15ull) >> 51;
    while (g.kept[at].key && g.kept[at].key != key) at = (at + 1) % SLOTS;
    if (!g.kept[at].key) {
        Slot slot = carve_glyph(code, weight, px);
        at = (key * 0x9E3779B97F4A7C15ull) >> 51;
        while (g.kept[at].key) at = (at + 1) % SLOTS;
        g.kept[at] = (Kept){ key, slot };
        g.kept_len++;
    }
    *out = g.kept[at].slot;
}

uint32_t bc_png(const uint8_t *path, size_t len) {
    SDL_Surface *picture = read_back(g.target_frame, g.target.w, g.target.h);
    if (picture) SDL_FlipSurface(picture, SDL_FLIP_VERTICAL);
    char *name = text_of(path, len);
    bool ok = picture && save_picture(picture, name);
    free(name);
    SDL_DestroySurface(picture);
    return ok;
}

void bc_yield(void) {
#ifdef _WIN32
    AllowSetForegroundWindow(ASFW_ANY);
#endif
}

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

static void sink(float *out, uint32_t n) {
    uint64_t read = atomic_load_explicit(&a.read, memory_order_relaxed), have = atomic_load_explicit(&a.wrote, memory_order_acquire) - read;
    float loud = atomic_load_explicit(&a.music, memory_order_relaxed);
    double ran = 0.0;
    for (uint32_t i = 0; i < n && a.afloat > 0.0; i++) {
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

static void sound(float *out, uint32_t n, double host) {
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
        for (uint32_t k = 0; k < n && v->at < v->len; k++, v->at += v->rate) {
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
        for (uint32_t k = 0; k < n; k++) {
            l->level += (goal - l->level) * 0.004f;
            const float *s = a.samples[l->now] + l->at * 2;
            out[k * 2] += s[0] * l->level * MIN(1.0f, 1.0f - pan);
            out[k * 2 + 1] += s[1] * l->level * MIN(1.0f, 1.0f + pan);
            l->at = (l->at + 1) % a.lengths[l->now];
        }
    }
}

static void render(float *out, uint32_t n, double host) {
    memset(out, 0, n * 8);
    if (SDL_TryLockSpinlock(&a.lock)) {
        bool ready = atomic_load_explicit(&a.ready, memory_order_acquire), rolling = a.rolling && ready;
        if (ready) {
            uint64_t next = atomic_load_explicit(&a.read, memory_order_relaxed);
            if (a.pos >= 0) a.now = atomic_load_explicit(&a.wrote, memory_order_acquire) > next ? a.pace[next % TAPE] : a.last;
            if (a.sinks > 0.0) a.now *= a.afloat;
            mark(host, rolling);
        }
        if (rolling && a.sinks > 0.0) sink(out, n);
        else if (rolling) {
            uint32_t k = a.pos < 0 ? (uint32_t)MIN((int64_t)n, -a.pos) : 0;
            uint64_t read = atomic_load_explicit(&a.read, memory_order_relaxed);
            uint64_t have = atomic_load_explicit(&a.wrote, memory_order_acquire) - read;
            uint32_t m = (uint32_t)MIN((uint64_t)(n - k), have);
            float want = atomic_load_explicit(&a.music, memory_order_relaxed), step = (want - a.music_now) / n;
            double ran = k * a.now;
            for (uint32_t i = 0; i < m; i++) {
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
        SDL_UnlockSpinlock(&a.lock);
    }
    sieve(&a.low, atomic_load_explicit(&a.veil_low, memory_order_relaxed), 22049.0f, out, n);
    sieve(&a.high, atomic_load_explicit(&a.veil_high, memory_order_relaxed), 0.0f, out, n);
    if (SDL_TryLockSpinlock(&a.shelf)) {
        sound(out, n, host);
        SDL_UnlockSpinlock(&a.shelf);
    }
    float goal = atomic_load_explicit(&a.master, memory_order_relaxed), haste = atomic_load_explicit(&a.haste, memory_order_relaxed);
    for (uint32_t i = 0; i < n * 2; i++) {
        if (i % 2 == 0) a.mastered += (goal - a.mastered) * haste;
        out[i] = fmaxf(-1.0f, fminf(1.0f, out[i] * a.mastered));
    }
}

static void SDLCALL feed(void *ctx, SDL_AudioStream *stream, int more, int total) {
    double now = bc_now();
    a.clock += a.passed;
    if (now - a.asked > a.passed * 0.5) a.clock = fabs(now - a.clock) > 0.03 ? now : a.clock + (now - a.clock) * 0.02;
    a.asked = now;
    a.passed = 0.0;
    while (more > 0) {
        float out[CHUNK * 2];
        uint32_t n = (uint32_t)MIN(CHUNK, (more + 7) / 8);
        render(out, n, a.clock + a.passed);
        SDL_PutAudioStreamData(stream, out, (int)n * 8);
        a.passed += n / a.rate;
        more -= (int)n * 8;
    }
}

static void measure_device(void) {
    SDL_AudioSpec spec;
    int frames = 0;
    if (SDL_GetAudioDeviceFormat(SDL_GetAudioStreamDevice(a.stream), &spec, &frames)) a.latency = 2.0 * frames / spec.freq;
}

uint32_t bc_audio_open(void) {
    atomic_store(&a.haste, 1.0f);
    atomic_store(&a.master, 1.0f);
    a.mastered = 1.0f;
    SDL_SetHint(SDL_HINT_AUDIO_DEVICE_SAMPLE_FRAMES, "256");
    SDL_SetHint(SDL_HINT_AUDIO_DEVICE_STREAM_ROLE, "Game");
    SDL_AudioSpec spec = { SDL_AUDIO_F32, 2, 48000 };
    a.rate = 48000.0;
    if (!SDL_InitSubSystem(SDL_INIT_AUDIO)) return 0;
    if (SDL_GetAudioDeviceFormat(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, NULL)) a.rate = spec.freq;
    spec = (SDL_AudioSpec){ SDL_AUDIO_F32, 2, (int)a.rate };
    a.tape = calloc(TAPE, 8);
    a.pace = calloc(TAPE, 8);
    a.stream = SDL_OpenAudioDeviceStream(SDL_AUDIO_DEVICE_DEFAULT_PLAYBACK, &spec, feed, NULL);
    if (!a.stream) return 0;
    measure_device();
    a.alive = SDL_ResumeAudioStreamDevice(a.stream);
    return a.alive;
}

double bc_audio_rate(void) { return a.rate; }

static void end_worker(void) {
    atomic_store(&a.stop, true);
    SDL_WaitThread(a.worker, NULL);
    a.worker = NULL;
}

void bc_audio_close(void) {
    end_worker();
    SDL_DestroyAudioStream(a.stream);
    a.stream = NULL;
}

static void close_song(Song *s) {
    if (s->ogg) stb_vorbis_close(s->ogg);
    if (s->mp3) drmp3_uninit(s->mp3);
    free(s->mp3);
    SDL_free(s->wav);
    SDL_free(s->file);
    SDL_DestroyAudioStream(s->bend);
    *s = (Song){ 0 };
}

static bool open_song(Song *s, const char *path, double rate) {
    *s = (Song){ 0 };
    size_t len = 0;
    s->file = SDL_LoadFile(path, &len);
    if (!s->file || len < 4) {
        close_song(s);
        return false;
    }
    SDL_AudioSpec from = { SDL_AUDIO_F32, 0, 0 }, to = { SDL_AUDIO_F32, 2, (int)lround(rate) };
    uint8_t *wav = NULL;
    Uint32 size = 0;
    if (!memcmp(s->file, "OggS", 4)) {
        int why;
        s->ogg = stb_vorbis_open_memory(s->file, (int)len, &why, NULL);
        if (s->ogg) {
            stb_vorbis_info info = stb_vorbis_get_info(s->ogg);
            from.channels = info.channels;
            from.freq = (int)info.sample_rate;
        }
    } else if (!memcmp(s->file, "RIFF", 4) && SDL_LoadWAV_IO(SDL_IOFromConstMem(s->file, len), true, &from, &wav, &size)) {
        SDL_AudioSpec plain = { SDL_AUDIO_F32, from.channels, from.freq };
        uint8_t *bytes = NULL;
        int made = 0;
        if (SDL_ConvertAudioSamples(&from, wav, (int)size, &plain, &bytes, &made)) {
            s->wav = (float *)bytes;
            s->wav_len = (size_t)made / 4 / (size_t)from.channels;
        } else {
            from.channels = 0;
        }
        from.format = SDL_AUDIO_F32;
        SDL_free(wav);
    } else {
        s->mp3 = calloc(1, sizeof *s->mp3);
        if (drmp3_init_memory(s->mp3, s->file, len, NULL)) {
            from.channels = (int)s->mp3->channels;
            from.freq = (int)s->mp3->sampleRate;
            if (s->mp3->delayInPCMFrames == 529) s->mp3->delayInPCMFrames = 0;
        } else {
            free(s->mp3);
            s->mp3 = NULL;
        }
    }
    s->channels = from.channels;
    s->bend = from.channels ? SDL_CreateAudioStream(&from, &to) : NULL;
    if (!s->bend) close_song(s);
    return s->bend != NULL;
}

static uint32_t read_song(Song *s, float *out, uint32_t n) {
    float raw[CHUNK * 2];
    while (!s->dry && SDL_GetAudioStreamAvailable(s->bend) < (int)n * 8) {
        size_t room = CHUNK * 2 / (size_t)s->channels, made;
        const float *from = raw;
        if (s->ogg) {
            made = (size_t)stb_vorbis_get_samples_float_interleaved(s->ogg, s->channels, raw, (int)(room * s->channels));
        } else if (s->mp3) {
            made = (size_t)drmp3_read_pcm_frames_f32(s->mp3, room, raw);
        } else {
            made = MIN(room, s->wav_len - s->wav_at);
            from = s->wav + s->wav_at * s->channels;
            s->wav_at += made;
        }
        s->dry = made == 0;
        if (s->dry) SDL_FlushAudioStream(s->bend);
        else SDL_PutAudioStreamData(s->bend, from, (int)(made * s->channels * 4));
    }
    int got = SDL_GetAudioStreamData(s->bend, out, (int)n * 8);
    return got > 0 ? (uint32_t)got / 8 : 0;
}

static bool spill(const float *from, size_t n, uint64_t *wrote, double speed) {
    while (n > 0) {
        size_t held = *wrote - atomic_load_explicit(&a.read, memory_order_acquire), room = TAPE - held;
        if (atomic_load(&a.stop)) return false;
        if (a.live ? held > (size_t)(a.rate * 0.06) : room < CHUNK) {
            SDL_Delay(5);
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

static int SDLCALL decode(void *ctx) {
    SDL_SetCurrentThreadPriority(SDL_THREAD_PRIORITY_HIGH);
    bool slides = a.live && a.bends, bend = a.live ? !a.bends : a.tempo != 1.0;
    double read = slides ? 1.0 : a.pitch, speed = a.pitch * a.tempo;
    Song song;
    bool more = open_song(&song, a.path, a.rate / read);
    int64_t start = (int64_t)llround(a.from * 1e-3 * a.rate / speed);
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
    while (more && !atomic_load(&a.stop)) {
        uint32_t n = read_song(&song, chunk, CHUNK);
        if (n == 0) break;
        uint32_t skip = (uint32_t)MIN((int64_t)n, MAX(0, drop));
        drop -= skip;
        more = slides ? glide(&v, chunk + skip * 2, n - skip, &wrote) : bend ? stretch(&t, chunk + skip * 2, n - skip, &wrote) : spill(chunk + skip * 2, n - skip, &wrote, speed);
    }
    memset(chunk, 0, sizeof chunk);
    for (int i = 0; bend && more && i < 2; i++) more = stretch(&t, chunk, CHUNK, &wrote);
    free(t.in);
    free(t.jolt);
    free(t.tail);
    close_song(&song);
    if (!atomic_load(&a.stop)) {
        atomic_store(&a.ended, true);
        atomic_store(&a.ready, true);
    }
    return 0;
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
    end_worker();
    measure_device();
    SDL_LockSpinlock(&a.lock);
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
    SDL_UnlockSpinlock(&a.lock);
    free(a.path);
    a.path = text_of(path, len);
    atomic_store(&a.stop, false);
    a.worker = SDL_CreateThread(decode, "song", NULL);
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
    SDL_LockSpinlock(&a.lock);
    a.rolling = on != 0;
    a.sinks = 0.0;
    SDL_UnlockSpinlock(&a.lock);
}

void bc_song_sink(double seconds) {
    if (!a.alive) {
        bc_song_roll(0);
        return;
    }
    SDL_LockSpinlock(&a.lock);
    a.sinks = seconds;
    a.afloat = 1.0;
    a.part = 0.0;
    SDL_UnlockSpinlock(&a.lock);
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
    SDL_LockSpinlock(&a.shelf);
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
    SDL_UnlockSpinlock(&a.shelf);
    while (n) free(old[--n]);
}

uint32_t bc_sample_file(const uint8_t *path, size_t len) {
    if (a.samples_len == SAMPLES || a.rate == 0.0) return 0;
    char *name = text_of(path, len);
    SDL_PathInfo info;
    Song song = { 0 };
    bool there = SDL_GetPathInfo(name, &info), ok = there && open_song(&song, name, a.rate);
    free(name);
    if (!ok) return there && info.size < 256 ? NOTHING : 0;
    size_t have = 0, room = 0, most = (size_t)(a.rate * LONGEST);
    float *data = NULL;
    while (have < most) {
        if (room - have < CHUNK) data = realloc(data, (room += CHUNK * 8) * 8);
        uint32_t n = read_song(&song, data + have * 2, CHUNK);
        if (n == 0) break;
        have += n;
    }
    close_song(&song);
    if (have == 0) {
        free(data);
        return NOTHING;
    }
    a.samples[a.samples_len] = realloc(data, have * 8);
    a.lengths[a.samples_len] = (uint32_t)have;
    return a.samples_len++;
}

static int SDLCALL scan(void *ctx) {
    Scan *s = ctx;
    Song song = { 0 };
    bool more = open_song(&song, s->path, SCAN_RATE);
    float chunk[CHUNK * 2], *peaks = NULL;
    size_t at = 0, len = 0, room = 0;
    while (more && atomic_load(&w.turn) == s->turn) {
        uint32_t n = read_song(&song, chunk, CHUNK);
        if (n == 0) break;
        size_t want = (at + n) / SCAN_STEP + 1;
        if (want > room) {
            peaks = realloc(peaks, want * 2 * sizeof *peaks);
            memset(peaks + room, 0, (want * 2 - room) * sizeof *peaks);
            room = want * 2;
        }
        for (uint32_t i = 0; i < n; i++, at++) peaks[at / SCAN_STEP] = MAX(peaks[at / SCAN_STEP], fabsf(chunk[i * 2] + chunk[i * 2 + 1]) * 0.5f);
        len = want;
    }
    close_song(&song);
    SDL_LockSpinlock(&w.lock);
    if (atomic_load(&w.turn) == s->turn) {
        w.peaks = peaks;
        w.len = len ? (uint32_t)len : 1;
        peaks = NULL;
    }
    SDL_UnlockSpinlock(&w.lock);
    free(peaks);
    free(s->path);
    free(s);
    return 0;
}

void bc_scan(const uint8_t *path, size_t len) {
    SDL_LockSpinlock(&w.lock);
    uint32_t turn = atomic_fetch_add(&w.turn, 1) + 1;
    free(w.peaks);
    w.peaks = NULL;
    w.len = 0;
    SDL_UnlockSpinlock(&w.lock);
    Scan *s = calloc(1, sizeof *s);
    s->turn = turn;
    s->path = text_of(path, len);
    SDL_DetachThread(SDL_CreateThread(scan, "scan", s));
}

uint32_t bc_scanned(float *out, size_t n) {
    SDL_LockSpinlock(&w.lock);
    uint32_t len = w.len;
    if (w.peaks) memcpy(out, w.peaks, MIN(n, len) * sizeof *out);
    SDL_UnlockSpinlock(&w.lock);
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
    uint32_t n = MIN(g.report.photons, LATEST);
    double sum = 0.0;
    for (uint32_t i = 1; i <= n; i++) sum += g.photons[(g.report.photons - i) % TAPS];
    return n ? sum / n : 0.0;
}

void bc_report(Report *out) {
    *out = g.report;
    uint32_t taps = MIN(g.report.photons, (uint32_t)TAPS), frames = MAX(1, g.report.frames);
    qsort(g.photons, taps, sizeof(double), rising);
    out->photon_ms = taps ? g.photons[taps / 2] : 0.0;
    out->lead_ms = g.lead_sum / frames;
    out->gpu_ms = g.gpu_sum / frames;
    out->sounds = atomic_load(&a.heard);
    out->sound_ms = out->sounds ? atomic_load(&a.heard_us) / 1e3 / out->sounds : 0.0;
    out->stalls = atomic_load(&a.stalls);
}
