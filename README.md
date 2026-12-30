# SpineLabel for IsiX and Horos (macOS)

Semi-automatic vertebra labelling for the **IsiX DICOM Viewer** and **Horos**, in the manner of
the OsiriX MD "Spine Labeling" plugin. You click the discs once on a sagittal or coronal image;
every series of the study then shows the levels: vertebra labels beside the bodies on
sagittal/coronal images, and the vertebra or disc level on each axial slice.

> Labels are an aid, not a diagnosis. Always confirm the count (transitional vertebrae,
> 11 or 13 rib-bearing vertebrae, 4 or 6 lumbar vertebrae) before reporting a level.

## Download

Current version: **1.6**. Click the package for your viewer:

| Viewer | Download | macOS | Mac |
|---|---|---|---|
| IsiX DICOM Viewer 6+ (GitHub build) | [**SpineLabel-IsiX-1.6.zip**](https://github.com/ArtemSobolev95/SpineLabel-macOS/raw/main/downloads/SpineLabel-IsiX-1.6.zip) | 15 or later | Apple silicon and Intel |
| Horos 4.0.x (3.3.x untested) | [**SpineLabel-Horos-1.6.zip**](https://github.com/ArtemSobolev95/SpineLabel-macOS/raw/main/downloads/SpineLabel-Horos-1.6.zip) | 11 or later | Apple silicon and Intel |

The App Store version of IsiX loads no plugins; use the
[GitHub build of IsiX](https://github.com/ThalesMMS/IsiX-DICOM-Viewer-macOS/releases).

### Install

1. Quit the viewer.
2. Unzip the package and double-click **Install SpineLabel.command**.
   If macOS says the developer cannot be verified: System Settings › Privacy & Security ›
   *Open Anyway*, then double-click it again.
3. Open the viewer. *Plugins › Plugins Manager* should list SpineLabel as loaded.

Toolbar button: right-click the viewer toolbar › *Customize Toolbar…* and drag **Spine Labeling** onto it.

## How to use

1. Open the study and a sagittal (or coronal) series in which the discs are visible.
2. *Plugins › ROI Tools › Spine Labeling* (or the toolbar button). The panel opens.
3. Check the known disc: it is set from the study description (see below). Change it if needed.
4. Click **Place Disc Points**: the open polygon tool is selected. Click the centre of each disc,
   top to bottom or bottom to top, and double-click the last disc. The disc names appear next
   to the points; the plugin works out the direction itself.
5. Check the names. Drag a point onto the centre of its disc if needed; you may add or delete points.
6. Click **Apply Labels**. All open series of the study are labelled:
   - sagittal/coronal images: C1 … S1 beside each vertebral body, placed across the local
     direction of the spine (so they stay level with the bodies in kyphosis and lordosis);
   - axial images: the level at that slice, e.g. "L4", or "L4/L5" at a disc.

   Series of the study opened later are labelled automatically.

### Fewer clicks: every second disc

Turn on **Click every second disc** and click the known disc first, then every second one, e.g.
L5/S1, L3/L4, L1/L2, T11/T12: 4 clicks instead of 7. After the double-click the plugin adds the
discs between, on a smooth curve through your points and in proportion to the usual heights of the vertebrae.
They are ordinary points: check them and drag any that is off its disc before applying the labels.

The panel warns if the distances do not fit, e.g. when a disc was clicked without skipping one.
Place every disc yourself after a vertebral fracture or fusion, and in marked scoliosis: there
the filled-in positions are less reliable.

### How the known disc is chosen

| Region in the description | Known disc |
|---|---|
| Cervical, cervicothoracic, whole spine | Highest, C2/C3 |
| Thoracic | Highest, C7/T1 |
| Lumbar, thoracolumbar | Lowest, L5/S1 |

The plugin looks at, in this order:

1. **Study Description**: C-Sp, CSPINE, Th Spine, L-Spine Own, LS spine, Spine^Cervical, HWS, rachis lombaire,
   шейный отдел … "T1"/"T2" are never read as thoracic, nor "CT" or "+C" as cervical.
2. **Series description / protocol name**, if the study description names no region, or several.
3. **Body Part Examined**.
4. **Your own earlier choice**: if none of these is recognised, the disc you apply is remembered for
   that study description.

The panel says where the choice came from, and warns if the study and series descriptions
disagree or nothing was recognised. A disc you choose by hand is kept while the study is open.
The rules are in `Sources/SpineLabelRegion.m`; `tests/run.sh` checks them.

Options: 11/12/13 thoracic and 4/5/6 lumbar vertebrae (back to 12 and 5 for each new study); disc levels on axial images; labels on
sagittal/coronal images; automatic labelling of series opened later. Other buttons: **Edit Discs**
(puts the saved disc points back to correct them), **Label Open Series**, **Remove Labels**.

The disc positions of each study are kept in `~/Library/Application Support/SpineLabel/`.
Labels are ordinary text ROIs. Series are labelled only if they share the frame of reference of
the series the discs were marked on.

## Build from source

Needs the Xcode command line tools.

    ./build.sh install                 # IsiX build, installed in ~/Library/Application Support/IsiX/Plugins
    TARGET=horos ./build.sh install    # Horos build
    TARGET=isix ./package.sh; TARGET=horos ./package.sh   # → dist/*.zip

## Licence

SpineLabel: BSD 3-Clause, © 2026 Artem Sobolev (see [LICENSE](LICENSE)).
`third_party/` holds viewer headers under the LGPL v3 (see `third_party/COPYING.LESSER`).
