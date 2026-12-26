//
//  SpineLabelRegion.m — SpineLabel plugin for IsiX DICOM Viewer and Horos
//  Copyright (c) 2026 Artem Sobolev. BSD 3-Clause licence (see LICENSE).
//
//  Descriptions are free text, so the rules look for how a region is written, not for a list of
//  complete names. To support another spelling, add it to a rule below and to tests/test_region.m.
//

#import "SpineLabelRegion.h"

static NSString *SLReplace(NSString *s, NSString *pattern, NSString *with)
{
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:NULL];
    return [re stringByReplacingMatchesInString:s options:0 range:NSMakeRange(0, [s length]) withTemplate:with];
}

static BOOL SLHas(NSString *s, NSString *pattern)
{
    return [s rangeOfString:pattern options:NSRegularExpressionSearch].location != NSNotFound;
}

// Word edges. Digits count as part of a word on the left, so the T of "3T" or "T2" is never a region.
#define SL_B  @"(?<![\\p{L}\\p{N}])"
#define SL_E  @"(?!\\p{L})"
#define SL_SP @"sp(?:ines?|in(?! echo)|i|n|inal|inale)?" SL_E
// One-letter regions. "ct" is left out on purpose: "CT spine" is the modality.
#define SL_CODE @"(?:ctl|cthl|cth|thl|tl|dl|ls|th|c|t|d|l|s)"

NSString *SLDescriptionKey(NSString *text)
{
    NSString *s = text ?: @"";
    s = SLReplace(s, @"(\\p{Ll})(\\p{Lu})", @"$1 $2");                    // LSpineOwn -> LSpine Own
    s = SLReplace([s decomposedStringWithCompatibilityMapping], @"\\p{M}+", @"");   // accents, full-width letters
    s = [s lowercaseString];
    s = SLReplace(s, @"[^\\p{L}\\p{N}]+", @" ");
    return [s stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
}

static SLRegions SLRegionsOfCodes(NSString *codes)
{
    SLRegions r = SLRegionNone;
    for (NSString *c in [codes componentsSeparatedByString:@" "]) {
        if (!SLHas(c, @"^" SL_CODE @"$")) continue;                       // "and", "+"
        if ([c rangeOfString:@"c"].location != NSNotFound) r |= SLRegionCervical;
        if (SLHas(c, @"[td]")) r |= SLRegionThoracic;
        if ([c rangeOfString:@"l"].location != NSNotFound) r |= SLRegionLumbar;
    }
    return r;
}

static SLRegions SLRegionsOfMatches(NSString *s, NSString *pattern)
{
    SLRegions r = SLRegionNone;
    NSRegularExpression *re = [NSRegularExpression regularExpressionWithPattern:pattern options:0 error:NULL];
    for (NSTextCheckingResult *m in [re matchesInString:s options:0 range:NSMakeRange(0, [s length])])
        r |= SLRegionsOfCodes([s substringWithRange:[m rangeAtIndex:1]]);
    return r;
}

SLRegions SLRegionsInText(NSString *text)
{
    if (![text length]) return SLRegionNone;

    // Contrast is also written with a C: "+C", "C+", "C+/-", "w/o C". Not when a spine word follows.
    NSString *raw = SLReplace(text, @"(?i)(?<![\\p{L}\\p{N}])(?:w/?o?|w/wo)[ /]+c(?![\\p{L}\\p{N}])(?![ _^-]*sp)", @" ");
    raw = SLReplace(raw, @"(?i)(?<=^|[\\s(/])\\+c(?![\\p{L}\\p{N}])(?![ _^-]*sp)", @" ");
    raw = SLReplace(raw, @"(?i)(?<![\\p{L}\\p{N}])c\\+(?=$|[\\s)/-])", @" ");

    NSString *s = SLDescriptionKey(raw);
    s = SLReplace(s, SL_B @"[23] ?d" SL_E, @" ");                         // 2D, 3 D
    // Cyrillic letters that look like C and T, typed before a Latin "sp".
    s = SLReplace(s, SL_B @"с(?= ?sp)", @"c");
    s = SLReplace(s, SL_B @"т(?= ?sp)", @"t");

    SLRegions r = SLRegionNone;

    // Letters before the word: C-Sp, Lsp, Th Spine, LS spine, "C and T spine", CTL-spine.
    r |= SLRegionsOfMatches(s, SL_B @"((?:" SL_CODE @" (?:and |und |et |y |e |u )?)*" SL_CODE @") ?" SL_SP);

    // Words, also inside compounds (cervicothoracic, thoracolumbar), and common misspellings.
    if (SLHas(s, SL_B @"cerv(?:ic(?!itis)|i?" SL_E @")")) r |= SLRegionCervical;
    if (SLHas(s, @"(?:th?ora[ck](?:i[ck]|al|aa|o)|" SL_B @"thorasic|" SL_B @"thor(?= ?sp))(?!\\p{L}* (?:aort|outlet|inlet|duct|wall))")) r |= SLRegionThoracic;
    if (SLHas(s, @"(?:lumb[ao]|lomb[ao]|" SL_B @"lumb(?:er)?" SL_E @"|" SL_B @"lumb(?= ?sp))")) r |= SLRegionLumbar;
    // "Dorsal" only with a word for the spine: also used for the hand and the foot.
    if (SLHas(s, @"dors(?:al|o)") && SLHas(s, @"(?:" SL_B SL_SP @"|column|colonn|colun|rachi|raqui|lumb|lomb|cervic)")) r |= SLRegionThoracic;

    // German and Dutch abbreviations.
    if (SLHas(s, SL_B @"(?:hws|cwk)" SL_E)) r |= SLRegionCervical;
    if (SLHas(s, SL_B @"(?:bws|twk)" SL_E)) r |= SLRegionThoracic;
    if (SLHas(s, SL_B @"(?:lws|lwk)" SL_E)) r |= SLRegionLumbar;

    // Russian, also in Latin letters. "Грудной" alone may be the chest.
    if (SLHas(s, SL_B @"(?:ше[йи]н|шоп" SL_E @"|she[iy]n(?:o|yi|yy|iy|y" SL_E @"))")) r |= SLRegionCervical;
    if (SLHas(s, SL_B @"(?:пояснич|поп" SL_E @"|пкоп" SL_E @"|po[jy]asnic|pkop" SL_E @")")) r |= SLRegionLumbar;
    if (SLHas(s, SL_B @"гоп" SL_E)) r |= SLRegionThoracic;
    if (SLHas(s, @"(?:грудн|grudn)(?!\\p{L}* (?:клетк|kletk))") && SLHas(s, @"(?:отдел|позвон|ше[йи]н|пояснич|otdel|pozvon|she[iy]n|asnic)")) r |= SLRegionThoracic;

    // Chinese and Japanese.
    if (SLHas(s, @"[颈頸頚]椎")) r |= SLRegionCervical;
    if (SLHas(s, @"胸椎")) r |= SLRegionThoracic;
    if (SLHas(s, @"腰椎")) r |= SLRegionLumbar;
    if (r) return r;

    // Weaker signs, only when nothing above was found.
    r |= SLRegionsOfMatches(s, SL_B SL_SP @" (" SL_CODE @"(?: " SL_CODE @")*)(?![\\p{L}\\p{N}])");       // Spine^C, SPINE - L
    if (SLHas(s, SL_B @"l s" SL_E)) r |= SLRegionLumbar;                                               // MRI L/S
    // Ranges of levels: C3-C7, C2-T1, L3-S1, Th4-Th8. Not T1-T2: those are sequence names.
    if (SLHas(s, SL_B @"c[1-7] (?:c?[2-7]|th?[1-3])(?![\\p{L}\\p{N}])")) r |= SLRegionCervical;
    if (SLHas(s, SL_B @"th[0-9]{1,2} (?:th)?[0-9]{1,2}(?![\\p{L}\\p{N}])")) r |= SLRegionThoracic;
    if (SLHas(s, SL_B @"l[1-5] (?:l?[2-6]|s1)(?![\\p{L}\\p{N}])")) r |= SLRegionLumbar;
    if (r) return r;

    // Last: "LUMBAR SPINE COMPLETE" is lumbar, but "SPINE COMPLETE" is the whole spine.
    if (SLHas(s, SL_B @"(?:whole|total|full|entire|complete|all) (?:the )?" SL_SP) ||
        SLHas(s, SL_B SL_SP @" (?:whole|total|full|entire|complete)" SL_E) ||
        SLHas(s, @"(?:panspin|holospin|neuroax|neurax|wholespin|весь позвон|всего позвон|все отдел|всех отдел|全脊)"))
        r = SLRegionWhole;
    return r;
}

SLRegions SLRegionsInBodyPart(NSString *code)
{
    if ([SLDescriptionKey(code) isEqualToString:@"ctspine"]) return SLRegionCervical | SLRegionThoracic;
    return SLRegionsInText(code);
}

BOOL SLIsSingleRegion(SLRegions r)
{
    return r == SLRegionCervical || r == SLRegionThoracic || r == SLRegionLumbar;
}

NSString *SLRegionTitle(SLRegions r)
{
    if (r == SLRegionWhole) return @"whole spine";
    NSMutableArray *names = [NSMutableArray array];
    if (r & SLRegionCervical) [names addObject:@"cervical"];
    if (r & SLRegionThoracic) [names addObject:@"thoracic"];
    if (r & SLRegionLumbar) [names addObject:@"lumbar"];
    return [names componentsJoinedByString:@" + "];
}

NSString *SLKnownDiscForRegions(SLRegions r, BOOL *lowest)
{
    BOOL low = NO;
    NSString *disc = nil;
    if (r == (SLRegionCervical | SLRegionLumbar)) disc = nil;             // two separate scans: could be either
    else if (r & SLRegionCervical) disc = @"C2/C3";
    else if (r & SLRegionLumbar) { disc = @"L5/S1"; low = YES; }
    else if (r & SLRegionThoracic) disc = @"C7/T1";
    if (lowest) *lowest = low;
    return disc;
}
