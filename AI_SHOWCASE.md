# How AI was used in Moo

A running log: what the AI agent did, what was kept, what was rejected, and who decided. The agent is Claude, running inside JetBrains Rider through JetBrains Air (and in a terminal session on the same project). Elena decides what the game is and approves every picture.

| Date | Task | What the agent did | Kept / rejected | Decided by |
|---|---|---|---|---|
| 2026-12-09 | Pick how the game works | The only brief was one sentence. The agent read the hackathon rules, the research for an earlier "hold until the guard looks" idea and the finished sibling game Quack, searched for existing UFO-and-cow games, then offered three ways to build Moo (moon bluff, claw-machine cow, flashlight hide-and-seek) with what each one is funny about. Elena added that the game must be funny | Option A, "I'm not a UFO, I'm the moon", kept; B and C kept only as fallbacks | Elena |
| 2026-12-09 | Plan to the deadline | Wrote a dated plan with rules, numbers and tests per task, and a list of the Quack booth code to port instead of rewriting. A second agent read it as a builder and found 17 gaps and contradictions (cargo sinking while watched, junk costing nothing, combo timing, missing fonts in the port list); all were fixed before approval | Approved | Elena |
| 2026-12-09 | Tooling | Copied GdUnit4 and the test and export scripts from Quack, aligned the project settings, checked the web build opens in a browser | Kept | Agent |
