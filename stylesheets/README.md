# New File

When adding a new stylesheet to the repository, currently, after merge, it must be added to https://liquipedia.net/commons/Special:ResourceLoaderArticles

# Breakpoints

Screen-width breakpoints live in `commons/Breakpoints.scss` as `$breakpoint-*` variables. Production compiles all stylesheets in one scope, so `Breakpoints.scss` must be listed before every other stylesheet in Special:ResourceLoaderArticles. Use range syntax: `( width >= $breakpoint-x )` from a tier, `( width < $breakpoint-x )` below it, and `( $breakpoint-x <= width < $breakpoint-y )` between two.
