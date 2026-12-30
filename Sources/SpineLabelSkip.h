//
//  SpineLabelSkip.h — SpineLabel plugin for IsiX DICOM Viewer and Horos
//  Fills in the discs between points placed on every second disc. Foundation only (see tests/).
//
//  Copyright (c) 2026 Artem Sobolev. BSD 3-Clause licence (see LICENSE).
//

#import <Foundation/Foundation.h>

// Usual distance (mm) between the discs above and below a vertebra ("L3"); 0 when unknown.
double SLUsualHeight(NSString *vertebra);

// points: the n clicked discs, highest first, in mm. heights: the usual heights of the 2(n-1)
// vertebrae between the first and the last of them, highest first. Returns the 2n-1 discs: the
// clicked ones unchanged, each skipped one on a smooth curve through them, divided by the heights.
NSArray *SLFillSkippedDiscs(NSArray *points, NSArray *heights);

// Index of the pair of clicked discs whose distance does not fit two vertebrae, compared with the
// other pairs; -1: none. *all is set when the distances as a whole do not fit (every disc clicked).
NSInteger SLUnusualGap(NSArray *points, NSArray *heights, BOOL *all);
