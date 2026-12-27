# CrickIt 0.13.0 source update
- Select a starting XI player, then a reserve to replace them in the same batting position. Reassign wicketkeeper if necessary.
- After a user batting wicket, choose an unused batter. Over-end strike rotation is preserved by replacing the unused player's scorecard slot, not changing the striker.
- Before user bowling and after completed overs, select an eligible bowler. Existing quotas and consecutive-over restrictions apply.
- Home EXIT opens a confirmation and saves profile settings before quitting.
- Existing completed tournament progress uses the existing save mechanism; unfinished matches are not newly persisted.
- Runtime tests and Android export pending: Godot executable and Android build tools unavailable in this environment.
