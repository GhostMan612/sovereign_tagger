# Flake diagnosis notes — tab_grabber_download_tasks_test.dart
# Work dir: ~/workspace/tagger-prs/flake-fix-2026-12-09/
# Main verified: aad5971d (9 Dec 2026 ~09:27 CST). Only open PR #190.

## CI failure signatures (verified from logs/48318333278-failed.log, logs/48314149891-failed.log)
- Run 48318333278 (main push, 14:00:54Z): "canceled download drops the task from the queue"
  Expected: empty. Actual: [ {id, url, formatId, exportMode, state: 'canceled', progress: 0.0, ...} ]
  (test line 199). The queue FILE still contained the task, already in state 'canceled'.
- Run 48314149891 (main push, 13:38:50Z): "retry starts a fresh download for the restored task"
  Expected: <1> Actual: <0> for downloadMediaCalls (test line 266).
  The retry tap never produced a downloadMedia invoke within the ~4s flush window.
- Runs 48316621231 / 48318451173 / 48321021614 --log-failed returned 0 lines (expired).
- The two failing tests flap INDEPENDENTLY (different runs, different tests).

## Production code under suspicion
- lib/tabs/tab_grabber.dart: _trackTask (line ~287), _updateTask (~302),
  _persistTasks (~283), _retryRestoredTask (~337), _startDownload (~567),
  cancel handling in _startDownload (~580: _updateTask(canceled, drop: true)).
- lib/core/download_task.dart: DownloadTaskStore.save() — snapshot is a LIST OF
  REFERENCES to mutable DownloadTask objects; payload is built (toJson) AFTER
  `await directory.create()`; saves are fire-and-forget (unawaited(_persistTasks()))
  with NO serialisation; tmp+rename means LAST RENAME WINS.

## Hypothesis H1 (cancel test) — concurrent-save lost update, PRODUCTION bug
- _trackTask -> save#1 starts, snapshot [task(fetchingInfo)], awaits create().
- downloadMedia mock returns canceled -> _updateTask mutates THE SAME task object
  (state=canceled), drops it from _tasks, save#2 starts, snapshot [].
- save#1 resumes after its await, serialises the MUTATED task -> payload has
  state 'canceled'; if save#1's rename lands after save#2's, the file ends up
  containing the canceled task FOREVER (no further persist is triggered).
- Timing-dependent (FS scheduling under CI load) -> flake. Matches the CI
  Actual exactly (task present, state 'canceled').
- Fix shape: serialise saves (a save queue / chained future in the store or
  in _persistTasks) AND/OR snapshot task VALUES (toJson at call time) so a
  later mutation cannot leak into an in-flight save. Serialising alone fixes
  the ordering; snapshotting alone fixes the mutation leak. Both is belt+braces.

## Hypothesis H2 (retry test) — NOT yet explained by H1
- The save race can explain the FILE being wrong (flushUntil timing out), but
  NOT downloadMediaCalls==0: _startDownload invokes downloadMedia after
  _trackTask, so a started download would show calls==1 even if the file race
  lost the task. So either the retry tap never started _startDownload, or
  _startDownload threw before the invoke. Candidates to check in repro:
  TapFeedback/Sfx.play, _ExportMode lookup, setState timing, tap targeting.
- NOTE: _retryRestoredTask also fires _persistTasks() R1 (snapshot []) BEFORE
  _startDownload's _trackTask save R2 (snapshot [newTask]) — same last-rename-
  wins race can empty the file even when the download DID start. So H1 may
  still be half the retry story (the flushUntil condition), with a second
  mechanism needed for calls==0.

## Repro plan
- flutter test --concurrency=1 test/tab_grabber_download_tasks_test.dart, 10x,
  TMPDIR=~/workspace/tagger-prs/flake-fix-2026-12-09/repro/tmp, Flutter 3.47.7.
- Record per-run pass/fail + which test failed in repro/runs.log.
