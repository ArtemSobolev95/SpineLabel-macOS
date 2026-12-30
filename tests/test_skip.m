// Checks the filling-in of skipped discs on simulated spines. Run: tests/run.sh
#import "../Sources/SpineLabelSkip.h"
#include <math.h>

static int failures = 0, checks = 0;
static void check(BOOL ok, const char *what) { checks++; if (!ok) { failures++; printf("FAIL %s\n", what); } }

static NSArray *names(void)
{
    NSMutableArray *a = [NSMutableArray array];
    for (int i = 3; i <= 7; i++) [a addObject:[NSString stringWithFormat:@"C%d", i]];
    for (int i = 1; i <= 12; i++) [a addObject:[NSString stringWithFormat:@"T%d", i]];
    for (int i = 1; i <= 5; i++) [a addObject:[NSString stringWithFormat:@"L%d", i]];
    return a;
}

// Discs along a curved spine; heights differ from the usual ones by up to +-vary and by a body size.
static NSArray *spine(NSArray *vertebrae, double size, double vary, double curve, double wave)
{
    NSMutableArray *d = [NSMutableArray arrayWithObject:[NSValue valueWithPoint:NSMakePoint(0, 0)]];
    double x = 0, y = 0, along = 0;
    for (NSString *v in vertebrae) {
        double h = SLUsualHeight(v) * size * (1 + vary * (2 * drand48() - 1));
        for (int k = 0; k < 20; k++) {                        // the tilt changes along the spine
            double tilt = curve * sin(2 * M_PI * along / wave);
            x += sin(tilt) * h / 20; y += cos(tilt) * h / 20; along += h / 20;
        }
        [d addObject:[NSValue valueWithPoint:NSMakePoint(x, y)]];
    }
    return d;
}

static NSArray *everySecond(NSArray *a)
{
    NSMutableArray *r = [NSMutableArray array];
    for (NSUInteger i = 0; i < [a count]; i += 2) [r addObject:[a objectAtIndex:i]];
    return r;
}

static NSArray *heightsOf(NSArray *v)
{
    NSMutableArray *r = [NSMutableArray array];
    for (NSString *s in v) [r addObject:@(SLUsualHeight(s))];
    return r;
}

int main(void)
{
    @autoreleasepool {
        srand48(7);
        NSArray *all = names();
        // Cervical C2/C3-T1/T2, thoracic C7/T1-T12/L1, lumbar T11/T12-L5/S1, whole spine.
        NSRange parts[] = {{0, 6}, {5, 12}, {16, 6}, {0, 22}};
        // Total curvature 34, 46, 60 and 50 degrees, over the length of the region (half a wave, mm).
        const double curves[] = {0.30, 0.40, 0.52, 0.44}, waves[] = {230, 560, 360, 400};
        const char *titles[] = {"cervical", "thoracic", "lumbar", "whole"};
        for (int p = 0; p < 4; p++) {
            NSArray *v = [all subarrayWithRange:parts[p]], *h = heightsOf(v);
            double worst = 0, sum = 0; int n = 0, falseAlarms = 0;
            for (int run = 0; run < 2000; run++) {
                NSArray *truth = spine(v, 0.8 + 0.4 * drand48(), 0.10, curves[p], waves[p]);
                NSArray *clicked = everySecond(truth), *filled = SLFillSkippedDiscs(clicked, h);
                if ([filled count] != [truth count]) { check(NO, "number of discs"); break; }
                for (NSUInteger i = 0; i < [truth count]; i++) {
                    NSPoint a = [[truth objectAtIndex:i] pointValue], b = [[filled objectAtIndex:i] pointValue];
                    double e = hypot(a.x - b.x, a.y - b.y);
                    if (i % 2 == 0) { if (e > 1e-9) { check(NO, "clicked disc moved"); } continue; }
                    worst = MAX(worst, e); sum += e; n++;
                }
                BOOL every = NO;
                if (SLUnusualGap(clicked, h, &every) >= 0 || every) falseAlarms++;
            }
            printf("%-9s filled-in discs: mean error %.1f mm, largest %.1f mm; false warnings %d of 2000\n", titles[p], sum / n, worst, falseAlarms);
            check(worst < 6, "error of a filled-in disc");
            check(falseAlarms == 0, "false warnings");

            // Every disc clicked by mistake: the plugin would number them two by two.
            NSArray *truth = spine(v, 1, 0.05, curves[p], waves[p]);
            NSUInteger m = [truth count] / 2 + 1;
            BOOL every = NO;
            SLUnusualGap([truth subarrayWithRange:NSMakeRange(0, m)], h, &every);
            check(every, "every disc clicked");
            // One neighbouring disc clicked without skipping.
            NSMutableArray *one = [everySecond(truth) mutableCopy];
            [one replaceObjectAtIndex:1 withObject:[truth objectAtIndex:1]];
            check(SLUnusualGap(one, h, &every) >= 0 && !every, "one disc not skipped");
        }
        check([SLFillSkippedDiscs(@[[NSValue valueWithPoint:NSMakePoint(1, 1)]], @[]) count] == 1, "one point");
        NSArray *two = SLFillSkippedDiscs(@[[NSValue valueWithPoint:NSMakePoint(0, 0)], [NSValue valueWithPoint:NSMakePoint(0, 10)]], @[]);
        check([two count] == 3 && fabs([[two objectAtIndex:1] pointValue].y - 5) < 1e-9, "two points, unknown heights");
        printf("%d checks, %d failed\n", checks, failures);
    }
    return failures ? 1 : 0;
}
