#include <stdio.h>
#include "../src/pbit_auto12h_crystals.h"
int main(void) { int r = pbit_auto12h_crystals_selfcheck(); printf("pbit_auto12h=%d\n", r); return r; }
