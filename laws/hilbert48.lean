import glean.speak
open glean

/-! closed-world 48-bit 3D Skilling Hilbert transform and Pass H carrier involution for pbit.
    written once and forward: hilbert48 maps (qx, qy, qz) in [0, 2^16)^3 into key48,
    and compiler-generated hilbert48_back recovers (qx, qy, qz) bit-for-bit with zero erasure. -/

world pbit_hilbert closed where
  registers
    key[k < 1]  : u64
    lane[k < 4] : u32
    x[k < 4]    : u32
    tmp[k]      : u32 lent
  fns
    pbit_bit_at(v, b) = (v >> b) & 1
    pbit_low_mask(b) = (1 << b) - 1
    pbit_tri_bit(v, b, sh) = ((v >> b) & 1) << (b * 3 + sh)
    pbit_key_axis(k, b, sh) = ((k >> (b * 3 + sh)) & 1) << b

/-- bijective 48-bit Skilling 3D Hilbert map (16 bits per axis) -/
law hilbert48() of pbit_hilbert {
  each s < 15 {
    let b = 15 - s
    let mask = pbit_low_mask(b)
    borrow tmp[1] {
      tmp[0] ^= pbit_bit_at(x[0], b)
      when tmp[0] == 1 { x[0] ^= mask }
      tmp[0] ^= pbit_bit_at(x[0], b)
    }
    borrow tmp[1] {
      tmp[0] ^= pbit_bit_at(x[1], b)
      when tmp[0] == 1 { x[0] ^= mask }
      when tmp[0] == 0 {
        x[0] ^= x[1] & mask
        x[1] ^= x[0] & mask
        x[0] ^= x[1] & mask
      }
      tmp[0] ^= pbit_bit_at(x[1], b)
    }
    borrow tmp[1] {
      tmp[0] ^= pbit_bit_at(x[2], b)
      when tmp[0] == 1 { x[0] ^= mask }
      when tmp[0] == 0 {
        x[0] ^= x[2] & mask
        x[2] ^= x[0] & mask
        x[0] ^= x[2] & mask
      }
      tmp[0] ^= pbit_bit_at(x[2], b)
    }
  }
  x[1] ^= x[0]
  x[2] ^= x[1]
  borrow tmp[1] {
    each s < 15 {
      let b = 15 - s
      when pbit_bit_at(x[2], b) == 1 { tmp[0] ^= pbit_low_mask(b) }
    }
    x[0] ^= tmp[0]
    x[1] ^= tmp[0]
    x[2] ^= tmp[0]
    tmp[0] ^= x[2] >> 1
  }
  each b < 16 {
    key[0] ^= pbit_tri_bit(x[0], b, 2) | pbit_tri_bit(x[1], b, 1) | pbit_tri_bit(x[2], b, 0)
  }
  each b < 16 {
    x[0] ^= pbit_key_axis(key[0], b, 2)
    x[1] ^= pbit_key_axis(key[0], b, 1)
    x[2] ^= pbit_key_axis(key[0], b, 0)
  }
}

/-- Pass H 4-lane normal-shell XOR carrier transform around vacuum 0x3F800000 -/
law pass_h_mask(m0, m1, m2, m3) of pbit_hilbert {
  lane[0] ^= m0 & 8388607
  lane[1] ^= m1 & 8388607
  lane[2] ^= m2 & 8388607
  lane[3] ^= m3 & 8388607
}

def main : IO Unit := speak "" pbit_hilbert [hilbert48.c, pass_h_mask.c]
