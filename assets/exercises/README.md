# Exercise data

- `catalog.json`: [free-exercise-db](https://github.com/yuhonas/free-exercise-db) at commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1`, public domain (Unlicense). Unused fields were removed, and so were its photos, which do not fit the app.
- `guides_es.json`: our Spanish guides, keyed by exercise id. `illustrations` is the number of pictures.
  `position` lists what to check in the picture: `picture` is its index and `points` are pixels of its 720 px side.
- `extra.json`: exercises the catalog lacks, in the same format.
- `families_es.json`: groups the ways (methods) of doing the same exercise. The first one is the default.
- `illustrations/`: figures from [Open Exercise Illustrations](https://github.com/hitmanrepo/open-exercise-illustrations) (CC0), made with AI by their author. `tool/exercise_illustrations` gives them the Gymora palette and paints the working muscle.
