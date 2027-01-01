#pragma once
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

static const uint8_t WOOD_HOVER[] = {
#embed "wood/hover.wav"
};
static const uint8_t WOOD_PRESS[] = {
#embed "wood/press.wav"
};
static const uint8_t WOOD_BACK[] = {
#embed "wood/back.wav"
};
static const uint8_t WOOD_ON[] = {
#embed "wood/on.wav"
};
static const uint8_t WOOD_OFF[] = {
#embed "wood/off.wav"
};
static const uint8_t WOOD_OPEN[] = {
#embed "wood/open.wav"
};
static const uint8_t WOOD_SHUT[] = {
#embed "wood/shut.wav"
};
static const uint8_t WOOD_NOTCH[] = {
#embed "wood/notch.wav"
};
static const uint8_t WOOD_SONG[] = {
#embed "wood/song.wav"
};
static const uint8_t WOOD_LEVEL[] = {
#embed "wood/level.wav"
};
static const uint8_t WOOD_LETTER[] = {
#embed "wood/letter.wav"
};
static const uint8_t WOOD_BEGIN[] = {
#embed "wood/begin.wav"
};
static const uint8_t WATER_HOVER[] = {
#embed "water/hover.wav"
};
static const uint8_t WATER_PRESS[] = {
#embed "water/press.wav"
};
static const uint8_t WATER_BACK[] = {
#embed "water/back.wav"
};
static const uint8_t WATER_ON[] = {
#embed "water/on.wav"
};
static const uint8_t WATER_OFF[] = {
#embed "water/off.wav"
};
static const uint8_t WATER_OPEN[] = {
#embed "water/open.wav"
};
static const uint8_t WATER_SHUT[] = {
#embed "water/shut.wav"
};
static const uint8_t WATER_NOTCH[] = {
#embed "water/notch.wav"
};
static const uint8_t WATER_SONG[] = {
#embed "water/song.wav"
};
static const uint8_t WATER_LEVEL[] = {
#embed "water/level.wav"
};
static const uint8_t WATER_LETTER[] = {
#embed "water/letter.wav"
};
static const uint8_t WATER_BEGIN[] = {
#embed "water/begin.wav"
};
static const uint8_t WELCOME_LAZER[] = {
#embed "welcome/lazer.wav"
};
static const uint8_t WELCOME_STABLE[] = {
#embed "welcome/stable.wav"
};
static const uint8_t GOODBYE_LAZER[] = {
#embed "goodbye/lazer.wav"
};
static const uint8_t GOODBYE_STABLE[] = {
#embed "goodbye/stable.wav"
};
static const struct { const uint8_t *wav; size_t size; } CLIPS[] = {
    { WOOD_HOVER, sizeof WOOD_HOVER },
    { WOOD_PRESS, sizeof WOOD_PRESS },
    { WOOD_BACK, sizeof WOOD_BACK },
    { WOOD_ON, sizeof WOOD_ON },
    { WOOD_OFF, sizeof WOOD_OFF },
    { WOOD_OPEN, sizeof WOOD_OPEN },
    { WOOD_SHUT, sizeof WOOD_SHUT },
    { WOOD_NOTCH, sizeof WOOD_NOTCH },
    { WOOD_SONG, sizeof WOOD_SONG },
    { WOOD_LEVEL, sizeof WOOD_LEVEL },
    { WOOD_LETTER, sizeof WOOD_LETTER },
    { WOOD_BEGIN, sizeof WOOD_BEGIN },
    { WATER_HOVER, sizeof WATER_HOVER },
    { WATER_PRESS, sizeof WATER_PRESS },
    { WATER_BACK, sizeof WATER_BACK },
    { WATER_ON, sizeof WATER_ON },
    { WATER_OFF, sizeof WATER_OFF },
    { WATER_OPEN, sizeof WATER_OPEN },
    { WATER_SHUT, sizeof WATER_SHUT },
    { WATER_NOTCH, sizeof WATER_NOTCH },
    { WATER_SONG, sizeof WATER_SONG },
    { WATER_LEVEL, sizeof WATER_LEVEL },
    { WATER_LETTER, sizeof WATER_LETTER },
    { WATER_BEGIN, sizeof WATER_BEGIN },
    { WELCOME_LAZER, sizeof WELCOME_LAZER },
    { WELCOME_STABLE, sizeof WELCOME_STABLE },
    { GOODBYE_LAZER, sizeof GOODBYE_LAZER },
    { GOODBYE_STABLE, sizeof GOODBYE_STABLE },
};
enum { WAV_SIDES = 22, WAV_HEAD = 44, CLIP_RATE = 48000 };

static float *clip_at(uint32_t i, double rate, uint32_t *len) {
    size_t sides = CLIPS[i].wav[WAV_SIDES], have = (CLIPS[i].size - WAV_HEAD) / 2 / sides, want = (size_t)(have * rate / CLIP_RATE);
    int16_t *in = calloc((have + 3) * sides, 2);
    memcpy(in + sides, CLIPS[i].wav + WAV_HEAD, have * sides * 2);
    float *out = malloc(want * 8 + 8);
    for (size_t k = 0; k < want; k++) {
        double at = k * CLIP_RATE / rate;
        size_t j = (size_t)at;
        float t = (float)(at - j);
        for (size_t side = 0; side < 2; side++) {
            const int16_t *s = in + j * sides + side % sides;
            float a = s[0], b = s[sides], c = s[sides * 2], d = s[sides * 3];
            out[k * 2 + side] = (b + 0.5f * t * (c - a + t * (2.0f * a - 5.0f * b + 4.0f * c - d + t * (3.0f * (b - c) + d - a)))) / 32768.0f;
        }
    }
    free(in);
    *len = (uint32_t)want;
    return out;
}
