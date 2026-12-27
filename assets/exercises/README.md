# Exercise data

- `catalog.json`: the exercises that have a guide, with their muscles and equipment. `name` is in English and only used to search. Most come from [free-exercise-db](https://github.com/yuhonas/free-exercise-db) at commit `a304abf2afcf2d2e89db658431f2a1ae52b5ebf1`, public domain (Unlicense); six are ours.
- `guides_es.json`: our Spanish guides, keyed by exercise id. `illustrations` is the number of pictures.
  `tracksTime`, `perSide` and `assisted` say how to count it: in seconds, for each side, or on a machine where more weight helps more.
  `position` lists what to check in the picture: `picture` is its index and `points` are pixels of its 720 px side.
- `families_es.json`: groups the ways (methods) of doing the same exercise. The first one is the default.
- `warm_up_es.json`: what to do before training. `cardio` comes first in every routine and `movements` are chosen by the `muscles` they get ready, named as in `MuscleGroup`. `pictures` are the start and the end of the movement. The order in the file is the order in the app.
- `illustrations/`: figures from [Open Exercise Illustrations](https://github.com/hitmanrepo/open-exercise-illustrations) (CC0), made with AI by their author. `tool/exercise_illustrations` gives them the Gymora palette and paints the working muscle.
- `warm_up/`: the figures to warm up, made in the same way from `warm_up.json` in that tool.
- `muscles/`: a close-up of each muscle group, made from the same figures and named as in `MuscleGroup`. Add one to `groups.json` in that tool when an exercise works a new group.
