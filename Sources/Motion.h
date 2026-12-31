#pragma once
#include <stdbool.h>
#include <math.h>

enum { PSMinTick = 10, PSDefaultTick = 40, PSMaxTick = 120 };

// Keep slider and button changes on an integer grid. Persist doubles for Beta 2.
static inline int factorTick(double factor) {
    if (!isfinite(factor) || factor < PSMinTick / 10. || factor > PSMaxTick / 10.)
        return PSDefaultTick;
    return (int)lround(factor * 10);
}

static inline double tickFactor(int tick) {
    return (tick < PSMinTick ? PSMinTick : tick > PSMaxTick ? PSMaxTick : tick) / 10.;
}

static inline bool activeFactor(double factor) {
    return factor > 1 && factor <= PSMaxTick / 10.;
}

// Retain the original threshold at every old setting. Above 4×, give
// faster flicks more room. Only the extra movement stops at the threshold.
static inline double pageThreshold(double factor) {
    return fmax(6., 1.5 * factor);
}

typedef struct {
    double previous, lastSample, lastMove, base, peak, lastSpeed;
    int direction, run;
} Motion;

static inline void motionReset(Motion *m) {
    *m = (Motion){ .previous = NAN };
}

static inline bool shouldSample(bool previewFront, bool asleep, bool sessionAway,
                                bool screenOff, double factor) {
    return previewFront && !asleep && !sessionAway && !screenOff && activeFactor(factor);
}

// Positions are fractions of the scroll range. Use monotonic time in seconds.
// Only the caller knows whether Preview accepted a write. Pass its actual
// readback to motionCommit to avoid counting our own movement as a new input.
static inline double motionStep(Motion *m, double value, double now, long pages,
                                double factor, bool eligible) {
    double from = m->previous, dt = now - m->lastSample;
    m->lastSample = now;
    m->previous = value;
    if (!isfinite(from) || !isfinite(value) || dt > .12 || dt <= 0) {
        m->run = 0;
        return value;
    }
    double delta = value - from;
    if (fabs(delta) < 1e-8) return value;
    double scale = fmax(1, pages - 1);
    if (!eligible || !activeFactor(factor) || pages < 2 ||
        fabs(delta) * scale > 1.15 || value <= 0 || value >= 1) {
        m->run = 0;
        return value;
    }
    int direction = delta > 0 ? 1 : -1;
    double gap = now - m->lastMove;
    if (!m->run || gap > .105 || direction != m->direction) {
        m->run = 0;
        m->direction = direction;
        m->base = from;
        m->lastSpeed = m->peak = 0;
    }
    m->run++;
    m->lastMove = now;
    double speed = fabs(delta) * scale / fmax(dt, .016);
    // Preserve a smoothly decaying flick. A sudden drop into the precision
    // range, or a tiny move after a pause, must not inherit peak gain.
    // Keep base unchanged so this cannot grant a second distance allowance.
    if (speed <= 1 && (gap >= .050 || (m->lastSpeed >= 3 && speed <= m->lastSpeed * .2)))
        m->peak = 0;
    m->lastSpeed = speed;
    m->peak = fmax(m->peak, speed);
    double gain = 1 + (factor - 1) * fmin(1, fmax(0, (m->peak - 1) / 5));
    double limit = pageThreshold(factor);
    double distance = fabs(value - m->base);
    if (m->run < 2 || gain <= 1 || distance * scale >= limit) return value;
    double bonus = fmin(fabs(delta) * (gain - 1), limit / scale - distance);
    return fmin(1, fmax(0, value + direction * bonus));
}

static inline void motionCommit(Motion *m, double actual) {
    m->previous = actual;
}
