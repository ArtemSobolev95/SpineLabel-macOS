//
//  SpineLabelRegion.h — SpineLabel plugin for IsiX DICOM Viewer and Horos
//  Which part of the spine a study or series description names. Foundation only (see tests/).
//
//  Copyright (c) 2026 Artem Sobolev. BSD 3-Clause licence (see LICENSE).
//

#import <Foundation/Foundation.h>

typedef NS_OPTIONS(NSUInteger, SLRegions) {
    SLRegionNone     = 0,
    SLRegionCervical = 1 << 0,
    SLRegionThoracic = 1 << 1,
    SLRegionLumbar   = 1 << 2,
    SLRegionWhole    = SLRegionCervical | SLRegionThoracic | SLRegionLumbar
};

// The regions named in a free-text description; none when it names no part of the spine.
SLRegions SLRegionsInText(NSString *text);

// The same for the DICOM Body Part Examined code (CSPINE, LSSPINE, CTSPINE, ...).
SLRegions SLRegionsInBodyPart(NSString *code);

BOOL SLIsSingleRegion(SLRegions r);

// "cervical", "thoracic + lumbar", "whole spine"
NSString *SLRegionTitle(SLRegions r);

// The usual known disc for the regions, and whether it is the lowest one. nil: no sensible choice.
NSString *SLKnownDiscForRegions(SLRegions r, BOOL *lowest);

// A description reduced to its words, so that "Spine^Own " and "SPINE - own" are the same key.
NSString *SLDescriptionKey(NSString *text);
