import 'diseases.dart';

/// The extra photos the crop doctor can ask for when one photo is not enough.
/// Each view shows a different part, so it can tell look-alike problems apart.
/// Labels and how-to text are in l10n/photo_view_strings.dart (`view.NAME`).
enum PhotoView {
  leafTop,
  leafUnder,
  youngLeaf,
  wholeClump,
  stemBase,
  stemCut,
  panicle,
  capsule,
  capsuleCut,
  root,
  rhizome,
}

PhotoView? photoViewByName(String? name) => PhotoView.values.asNameMap()[name];

/// Where to look to confirm each problem, best view first. Sent to the AI as a
/// hint, and used by the demo to pick which photos to ask for.
const Map<String, List<PhotoView>> _views = {
  'cd_capsule_rot': [PhotoView.capsule, PhotoView.panicle],
  'cd_rhizome_rot': [
    PhotoView.stemBase,
    PhotoView.rhizome,
    PhotoView.wholeClump,
  ],
  'cd_fusarium': [
    PhotoView.stemBase,
    PhotoView.stemCut,
    PhotoView.panicle,
    PhotoView.wholeClump,
  ],
  'cd_leaf_blight': [PhotoView.leafTop, PhotoView.wholeClump],
  'cd_tender_leaf_blight': [PhotoView.youngLeaf, PhotoView.leafTop],
  'cd_leaf_blotch': [PhotoView.leafTop, PhotoView.leafUnder],
  'cd_leaf_rust': [PhotoView.leafUnder, PhotoView.leafTop],
  'cd_leaf_spot': [PhotoView.leafTop, PhotoView.leafUnder],
  'cd_capsule_tip_rot': [PhotoView.capsule, PhotoView.panicle],
  'cd_damping_off': [PhotoView.stemBase, PhotoView.root],
  'cd_katte': [PhotoView.youngLeaf, PhotoView.wholeClump],
  'cd_bacterial_wilt': [
    PhotoView.panicle,
    PhotoView.stemCut,
    PhotoView.wholeClump,
  ],
  'cd_thrips': [PhotoView.capsule, PhotoView.panicle, PhotoView.leafUnder],
  'cd_shoot_borer': [
    PhotoView.stemBase,
    PhotoView.stemCut,
    PhotoView.youngLeaf,
  ],
  'cd_root_grub': [PhotoView.root, PhotoView.wholeClump],
  'cd_nematode': [PhotoView.root, PhotoView.wholeClump],
  'cd_potash': [PhotoView.leafTop, PhotoView.wholeClump],
  'cd_spider_mite': [PhotoView.leafUnder],
  'cd_scale': [PhotoView.stemBase],
  'cd_whitefly': [PhotoView.leafUnder],
  'cd_aphid': [PhotoView.youngLeaf, PhotoView.leafUnder],
  'cd_shoot_fly': [PhotoView.youngLeaf, PhotoView.stemCut],
  'cd_hairy_caterpillar': [PhotoView.leafTop],
  'cd_early_capsule_borer': [PhotoView.capsuleCut, PhotoView.panicle],
  'cd_lace_bug': [PhotoView.leafUnder],
  'pp_quick_wilt': [PhotoView.stemBase, PhotoView.root, PhotoView.wholeClump],
  'pp_slow_decline': [PhotoView.root, PhotoView.wholeClump],
  'pp_anthracnose': [PhotoView.leafTop, PhotoView.panicle],
  'pp_pollu_beetle': [PhotoView.capsuleCut],
  'pp_stunted': [PhotoView.youngLeaf, PhotoView.wholeClump],
};

/// Best views to confirm [d]; falls back to its plant parts.
List<PhotoView> viewsFor(Disease d) =>
    _views[d.id] ??
    [
      for (final p in d.parts)
        switch (p) {
          PlantPart.leaf => PhotoView.leafTop,
          PlantPart.capsule => PhotoView.capsule,
          PlantPart.stem => PhotoView.stemBase,
          PlantPart.root => PhotoView.root,
        },
    ];

/// Views that separate the given look-alikes: first the views one of them
/// needs and the others don't, then the rest. At most [max].
List<PhotoView> separatingViews(List<Disease> candidates, {int max = 3}) {
  final lists = [for (final d in candidates) viewsFor(d)];
  final unique = <PhotoView>[];
  final shared = <PhotoView>[];
  // Walk best-first across candidates so each one gets its key view.
  for (var i = 0; i < 4; i++) {
    for (final l in lists) {
      if (i >= l.length) continue;
      final v = l[i];
      if (unique.contains(v) || shared.contains(v)) continue;
      (lists.where((o) => o.contains(v)).length == 1 ? unique : shared).add(v);
    }
  }
  return [...unique, ...shared].take(max).toList();
}

/// A photo the AI asked for, with its reason in the farmer's language.
class PhotoRequest {
  const PhotoRequest(this.view, this.why);
  final PhotoView view;
  final String why;
}
