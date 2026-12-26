#include <stdio.h>
#include "../src/pbit_w8_w9_crystals.h"

int main(void) {
    int rc = pbit_w8_w9_crystals_selfcheck();
    printf("pbit_w8_w9_crystals_selfcheck=%d\n", rc);
    return rc;
}
