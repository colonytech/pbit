# pbit mark primitive

the pbit mark is a corner of the 48-bit skilling hilbert transform of pbit, milled into a block and seen down the body diagonal.

## construction

the mark's own description gives its construction.

- pbit's 48-bit skilling 3d hilbert transform: keys 0 to 63 fill the 4 × 4 × 4 corner block of the 16 × 16 × 16 locality cube that keys 0 to 4095 fill
- drawn are the 30 curve edges lying on the faces x = 0, y = 0 and z = 0, as if the curve were milled into a solid block, in true isometric projection down the body diagonal from the origin
- each gap is a descent into the interior
- key 0, a vacuum coordinate (n3a trit 0), is the near vertex at the centre
- the curve leaves the block after key 63 for key 64, the next vacuum coordinate
- turned 120° about the centre, the figure is the order in which the 16 × 16 × 16 cube visits its sixty-four 4 × 4 × 4 blocks
- module 58, stroke 29, round joins and caps, ink height 377

## favicon

the [16 px favicon](../assets/favicon.svg) follows the order-1 path through the eight sub-blocks. the same outline appears in black on light screens and white on dark screens. the full mark retains all 30 face edges.

## frame

- viewbox `0 0 512 512`, one `<path id="mark">` with `fill-rule="evenodd"`, fill `#000000` in `assets/mark.svg` and `#ffffff` in `assets/mark-dark.svg`
- ink box `330.5 x 377`, centred on `(256, 256)`
- 7 closed subpaths in lowercase relative commands

## canon wrapper

- the path is written in lowercase relative commands with every coordinate kept to the digit, and renders before and after match pixel for pixel

## checks

- resvg renders the mark at 512, 64 and 32 px on `#ffffff` and `#000000`
- evenodd and nonzero renders match pixel for pixel
- the dark file differs from the light file in its fill value alone
