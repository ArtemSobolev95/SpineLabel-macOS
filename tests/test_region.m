// Checks the recognition of spine regions in descriptions. Run: tests/run.sh
#import "../Sources/SpineLabelRegion.h"

static int failures = 0, checks = 0;

static void expect(SLRegions want, NSArray *texts)
{
    for (NSString *t in texts) {
        SLRegions got = SLRegionsInText(t);
        checks++;
        if (got == want) continue;
        failures++;
        printf("FAIL \"%s\": got [%s], expected [%s]\n", [t UTF8String], [SLRegionTitle(got) UTF8String], [SLRegionTitle(want) UTF8String]);
    }
}

int main(void)
{
    @autoreleasepool {
        const SLRegions C = SLRegionCervical, T = SLRegionThoracic, L = SLRegionLumbar;
        expect(C, @[@"C-spine", @"Cervical", @"Cervical spine", @"C-Sp", @"C-Spine Own", @"C Sp", @"C Spine", @"CSPINE", @"csp",
                    @"C_SPINE", @"C.Spine", @"CSpineOwn", @"MRI CERVICAL SPINE W/O CONTRAST", @"MR C-SPINE W/WO C", @"Spine^C-Spine",
                    @"SPINE^CERVICAL", @"Spine C", @"CT C-spine", @"CT Cervical", @"3T C-Spine", @"3D C spine", @"Cerv. Sp.", @"CERV SPINE",
                    @"C-Spine+C", @"C-spine C+", @"C-Spine +C", @"MRT HWS", @"HWS nativ", @"IRM rachis cervical", @"RM columna cervical",
                    @"RM colonna cervicale", @"МРТ шейного отдела позвоночника", @"Шейный отдел", @"ШОП", @"sheynyi otdel", @"С-Sp" /* Cyrillic С */,
                    @"颈椎 MRI", @"頚椎", @"Ax T2 C3-C7", @"C2-T1", @"C-Spine routine T1 T2", @"with C-spine", @"cervical spine complete", @"MRI w/ C-Spine"]);
        expect(T, @[@"T Sp", @"Th Sp", @"Th-Spine", @"Thoracic Spine", @"Thoracic", @"T-spine", @"TSPINE", @"ThSpine", @"thsp", @"T_SPINE OWN",
                    @"Dorsal spine", @"D-Spine", @"MRI DORSAL SPINE", @"Thor Spine", @"Th-Sp Own", @"MRT BWS", @"CT T-SPINE", @"CT thoracic spine",
                    @"IRM rachis dorsal", @"columna dorsal", @"columna torácica", @"Thorakale Wirbelsäule", @"грудной отдел позвоночника", @"ГОП",
                    @"胸椎", @"Th4-Th8", @"Sag T2 T-spine", @"Т-Sp" /* Cyrillic Т */, @"T-SPINE +C"]);
        expect(L, @[@"L-Sp", @"L-Spine Own", @"Lsp", @"L-Spine", @"L Spine", @"LSPINE", @"LS Spine", @"L/S spine", @"LS-SPINE", @"Lumbar", @"Lumbosacral spine",
                    @"MRI LUMBAR SPINE WITHOUT CONTRAST", @"LUMBAR SPINE COMPLETE", @"LUMB SP", @"Lumber spine", @"Spine^L", @"SPINE - L",
                    @"MRI L-Spine W/O C", @"C+ L-Spine", @"+C L-spine", @"LSSPINE", @"MRT LWS", @"IRM rachis lombaire", @"RM colonna lombosacrale",
                    @"поясничный отдел", @"МРТ пояснично-крестцового отдела", @"ПКОП", @"PKOP", @"腰椎", @"Ax T2 L3-S1", @"L-Spine 3D", @"CT L-Spine", @"MRI L/S"]);
        expect(C | T, @[@"Cervicothoracic", @"C-T spine", @"C and T spine", @"Cervical and thoracic spine", @"C/T-Spine", @"C+T spine", @"шейно-грудной отдел"]);
        expect(T | L, @[@"Thoracolumbar", @"TL spine", @"T/L spine", @"ThL-Spine", @"T-spine and L-spine", @"BWS/LWS", @"dorsolumbar spine"]);
        expect(C | L, @[@"C-spine + L-spine", @"Cervical and lumbar", @"C + L Spine", @"C & L Spine"]);
        expect(SLRegionWhole, @[@"Whole spine", @"Total Spine", @"CTL Spine", @"C-T-L spine", @"Spine whole", @"Full spine", @"Neuroaxis",
                                @"Cervical Thoracic Lumbar", @"Весь позвоночник", @"C/T/L-Spine"]);
        // Nothing that names a region: must stay unrecognised.
        expect(SLRegionNone, @[@"", @"Spine", @"CT spine", @"CTspine", @"MRI SPINE", @"3D Spine", @"Spine Own", @"Brain", @"Sag T2", @"Sag T1", @"T2 TSE sag",
                               @"T1 T2", @"T1 SPIR", @"T2 SPAIR", @"T SPACE", @"T1 SP", @"T2 spin echo", @"T1 SPGR +C", @"T2 CS spine", @"Knee L", @"Shoulder L +C", @"Thorax", @"Chest CT",
                               @"MRI cervix", @"Pelvis C+", @"Thoracic aorta", @"Thoracic outlet", @"Dorsal wrist", @"органов грудной клетки", @"молочных желез",
                               @"Columbia protocol", @"Hospital", @"Special", @"Clinical", @"L Shoulder", @"Neck", @"STIR", @"Sacroiliac joints", @"5th finger", @"MRI Spine W/O C", @"SPINE +C", @"Spine C+"]);

        checks += 4;
        BOOL low;
        if (![SLKnownDiscForRegions(C, &low) isEqualToString:@"C2/C3"] || low) { failures++; puts("FAIL cervical disc"); }
        if (![SLKnownDiscForRegions(T, &low) isEqualToString:@"C7/T1"] || low) { failures++; puts("FAIL thoracic disc"); }
        if (![SLKnownDiscForRegions(L, &low) isEqualToString:@"L5/S1"] || !low) { failures++; puts("FAIL lumbar disc"); }
        if (SLKnownDiscForRegions(C | L, &low)) { failures++; puts("FAIL cervical + lumbar"); }
        checks++;
        if (SLRegionsInBodyPart(@"CTSPINE") != (C | T)) { failures++; puts("FAIL body part CTSPINE"); }
        printf("%d checks, %d failed\n", checks, failures);
    }
    return failures ? 1 : 0;
}
