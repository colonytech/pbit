import glean.speak
open glean

/-! closed-world reversible phi-fibonacci step & modular-rungs accumulator in glean 0.8.0.
    realizes Unifier.fibonacciStepEquiv (a, b) -> (b, a + b) and strung modular-product
    braiding on lent wires with foreign: [] and zero runtime checks asked. -/

world phi_ladder closed where
  registers
    f0[k < 1] : u64
    f1[k < 1] : u64
    acc[k < 1] : u64
    out[k < 92] : u64
    t[k] : u64 lent

/-- exact reversible Fibonacci step (f0, f1) -> (f1, f0 + f1) -/
law fib_step() of phi_ladder {
  f0[0] += f1[0]
  f0[0] <-> f1[0]
}

/-- strung lent-wire recording of the first 90 Fibonacci rung weights (k_fib[0..89]) -/
part read_f1 of phi_ladder { t[0] ^= f1[0] }

law fill_fib_table() of phi_ladder {
  each k < 90 {
    borrow t[1] {
      do read_f1
      out[k] ^= t[0]
      undo read_f1
    }
    do fib_step
  }
}

def main : IO Unit := speak "" phi_ladder [fib_step.c, fill_fib_table.c]
