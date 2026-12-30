//
//  SpineLabelSkip.m — SpineLabel plugin for IsiX DICOM Viewer and Horos
//  Copyright (c) 2026 Artem Sobolev. BSD 3-Clause licence (see LICENSE).
//

#import "SpineLabelSkip.h"

double SLUsualHeight(NSString *vertebra)
{
    // Approximate adult values. Only their proportions matter for the position of a filled-in disc.
    static const double c[] = {0, 0, 17, 17, 17, 17, 18};                                 // C1 ... C7
    static const double t[] = {19, 21, 22, 22.5, 23, 24, 24.5, 25, 26, 27.5, 29, 31, 32};  // T1 ... T13
    static const double l[] = {34, 35.5, 36.5, 37, 36, 36};                               // L1 ... L6
    if ([vertebra length] < 2) return 0;
    NSInteger n = [[vertebra substringFromIndex:1] integerValue];
    switch ([vertebra characterAtIndex:0]) {
        case 'C': return (n >= 1 && n <= 7) ? c[n - 1] : 0;
        case 'T': return (n >= 1 && n <= 13) ? t[n - 1] : 0;
        case 'L': return (n >= 1 && n <= 6) ? l[n - 1] : 0;
    }
    return 0;
}

static double SLHeightAt(NSArray *heights, NSUInteger i)
{
    double h = i < [heights count] ? [[heights objectAtIndex:i] doubleValue] : 0;
    return h > 0 ? h : 0;
}

static double SLGap(NSArray *points, NSUInteger i)
{
    NSPoint a = [[points objectAtIndex:i] pointValue], b = [[points objectAtIndex:i + 1] pointValue];
    return hypot(b.x - a.x, b.y - a.y);
}

NSArray *SLFillSkippedDiscs(NSArray *points, NSArray *heights)
{
    NSUInteger n = [points count];
    if (n < 2) return points;
    NSUInteger ns = n - 1;                                   // pairs of clicked discs
    double *h = calloc(ns, sizeof(double));                  // their distances
    NSPoint *s = calloc(ns, sizeof(NSPoint));                // direction of each pair
    NSPoint *d = calloc(n, sizeof(NSPoint));                 // direction of the curve at each point
    for (NSUInteger i = 0; i < ns; i++) {
        NSPoint a = [[points objectAtIndex:i] pointValue], b = [[points objectAtIndex:i + 1] pointValue];
        h[i] = MAX(SLGap(points, i), 1e-6);
        s[i] = NSMakePoint((b.x - a.x) / h[i], (b.y - a.y) / h[i]);
    }
    if (ns == 1) d[0] = d[1] = s[0];
    else {
        for (NSUInteger i = 1; i < ns; i++) {
            double w = h[i] / (h[i - 1] + h[i]);
            d[i] = NSMakePoint(w * s[i - 1].x + (1 - w) * s[i].x, w * s[i - 1].y + (1 - w) * s[i].y);
        }
        d[0] = NSMakePoint(2 * s[0].x - d[1].x, 2 * s[0].y - d[1].y);
        d[ns] = NSMakePoint(2 * s[ns - 1].x - d[ns - 1].x, 2 * s[ns - 1].y - d[ns - 1].y);
    }

    NSMutableArray *all = [NSMutableArray arrayWithObject:[points objectAtIndex:0]];
    for (NSUInteger i = 0; i < ns; i++) {
        double up = SLHeightAt(heights, 2 * i), down = SLHeightAt(heights, 2 * i + 1);
        double t = (up > 0 && down > 0) ? up / (up + down) : 0.5;
        double t2 = t * t, t3 = t2 * t;
        double p0 = 2 * t3 - 3 * t2 + 1, m0 = t3 - 2 * t2 + t, p1 = 3 * t2 - 2 * t3, m1 = t3 - t2;
        NSPoint a = [[points objectAtIndex:i] pointValue], b = [[points objectAtIndex:i + 1] pointValue];
        [all addObject:[NSValue valueWithPoint:NSMakePoint(
            p0 * a.x + p1 * b.x + h[i] * (m0 * d[i].x + m1 * d[i + 1].x),
            p0 * a.y + p1 * b.y + h[i] * (m0 * d[i].y + m1 * d[i + 1].y))]];
        [all addObject:[points objectAtIndex:i + 1]];
    }
    free(h); free(s); free(d);
    return all;
}

NSInteger SLUnusualGap(NSArray *points, NSArray *heights, BOOL *all)
{
    if (all) *all = NO;
    if ([points count] < 2) return -1;
    NSUInteger ns = [points count] - 1;
    NSMutableArray *ratios = [NSMutableArray array];         // measured / usual distance
    for (NSUInteger i = 0; i < ns; i++) {
        double usual = SLHeightAt(heights, 2 * i) + SLHeightAt(heights, 2 * i + 1);
        [ratios addObject:@(usual > 0 ? SLGap(points, i) / usual : 1.0)];
    }
    NSArray *sorted = [ratios sortedArrayUsingSelector:@selector(compare:)];
    double median = ([[sorted objectAtIndex:(ns - 1) / 2] doubleValue] + [[sorted objectAtIndex:ns / 2] doubleValue]) / 2;
    if (median < 0.65 || median > 1.5) { if (all) *all = YES; return -1; }
    if (ns < 3) median = 1;                                  // too few pairs to compare with each other
    NSInteger worst = -1;
    double worstBy = 0;
    for (NSUInteger i = 0; i < ns; i++) {
        double r = [[ratios objectAtIndex:i] doubleValue] / median;
        if (r >= 0.7 && r <= 1.35) continue;
        double by = fabs(log(MAX(r, 1e-6)));
        if (by > worstBy) { worstBy = by; worst = (NSInteger)i; }
    }
    return worst;
}
