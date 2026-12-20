import reverse_uno
import cavity_core

/-!
# pbit_merkle_spec — lean-first specification for `pbit` canonical domain-merkle bank commitments

binds `pbit`'s `237,600`-byte resident `softerspace` slab (`4096` sparse `n2` vault slots,
`1024`-entry involutory rewind ring, `32`-byte `imp-9` seal) and `pbit_bank_merkle_root`
(`gg.domain-merkle-root.v1`) directly to `leanonme.cavity_core.unified_cavity` and
`leanonme.jolt_spec.pass_h_carrier`.
-/

namespace pbit.merkle_spec

open leanonme.jolt_spec
open leanonme.cavity_core

def pbit_vault_slots : Nat := 4096
def merkle_max_children : Nat := 4096
def pbit_history_cap : Nat := 1024
def pbit_bits_per_petabit : Nat := 1000000000000000
def pbit_resident_slab_bytes : Nat := 237600

theorem pbit_vault_within_merkle_arity :
    pbit_vault_slots ≤ merkle_max_children := Nat.le_refl 4096

theorem pbit_resident_slab_exact :
    pbit_vault_slots * 40 + pbit_history_cap * 72 + 32 = pbit_resident_slab_bytes := rfl

theorem pbit_slab_scale_invariant (pbits1 pbits2 : Nat) :
    bounded_cavity_allocated pbit_resident_slab_bytes pbits1 0 =
    bounded_cavity_allocated pbit_resident_slab_bytes pbits2 0 := rfl

inductive merkle_child_kind where
  | leaf
  | subtree
  deriving DecidableEq, Repr

structure bank_leaf where
  coord_rank : Nat
  bank_id : Nat
  coord : Nat
  carrier : pass_h_carrier
  trit : n3a_trit
  kind : merkle_child_kind
  deriving DecidableEq, Repr

def bank_leaf_in_domain (num_pbits : Nat) (e : bank_leaf) : Prop :=
  e.bank_id < num_pbits ∧ e.coord < pbit_bits_per_petabit

def insert_by_rank (x : bank_leaf) : List bank_leaf → List bank_leaf
  | [] => [x]
  | y :: ys =>
      if x.coord_rank ≤ y.coord_rank then
        x :: y :: ys
      else
        y :: insert_by_rank x ys

def canon_order : List bank_leaf → List bank_leaf
  | [] => []
  | x :: xs => insert_by_rank x (canon_order xs)

def has_dup_adjacent : List bank_leaf → Bool
  | [] => false
  | [_] => false
  | a :: b :: rest => (a.coord_rank == b.coord_rank) || has_dup_adjacent (b :: rest)

def is_sorted_rank : List bank_leaf → Prop
  | [] => True
  | [_] => True
  | a :: b :: rest => a.coord_rank ≤ b.coord_rank ∧ is_sorted_rank (b :: rest)

def all_ranks_distinct : List bank_leaf → Prop
  | [] => True
  | x :: xs => (∀ y, y ∈ xs → x.coord_rank ≠ y.coord_rank) ∧ all_ranks_distinct xs

theorem insert_by_rank_length (x : bank_leaf) (xs : List bank_leaf) :
    (insert_by_rank x xs).length = xs.length + 1 := by
  induction xs with
  | nil => rfl
  | cons y ys ih =>
    simp only [insert_by_rank]
    split
    · rfl
    · simp [ih]

theorem canon_order_length (xs : List bank_leaf) :
    (canon_order xs).length = xs.length := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    simp [canon_order, insert_by_rank_length, ih]

private theorem insert_by_rank_comm (a b : bank_leaf) (xs : List bank_leaf)
    (h_ne : a.coord_rank ≠ b.coord_rank) :
    insert_by_rank a (insert_by_rank b xs) = insert_by_rank b (insert_by_rank a xs) := by
  induction xs with
  | nil =>
    simp only [insert_by_rank]
    by_cases hab : a.coord_rank ≤ b.coord_rank
    · have hba : ¬ (b.coord_rank ≤ a.coord_rank) := by omega
      simp [hab, hba]
    · have hba : b.coord_rank ≤ a.coord_rank := by omega
      simp [hab, hba]
  | cons y ys ih =>
    simp only [insert_by_rank]
    by_cases hby : b.coord_rank ≤ y.coord_rank <;> by_cases hay : a.coord_rank ≤ y.coord_rank
    · by_cases hab : a.coord_rank ≤ b.coord_rank
      · have hba : ¬ (b.coord_rank ≤ a.coord_rank) := by omega
        simp [insert_by_rank, hby, hay, hab, hba]
      · have hba : b.coord_rank ≤ a.coord_rank := by omega
        simp [insert_by_rank, hby, hay, hab, hba]
    · have hab : ¬ (a.coord_rank ≤ b.coord_rank) := by omega
      simp [insert_by_rank, hby, hay, hab]
    · have hba : ¬ (b.coord_rank ≤ a.coord_rank) := by omega
      simp [insert_by_rank, hby, hay, hba]
    · simp [insert_by_rank, hby, hay, ih]

theorem canon_order_swap_comm (a b : bank_leaf) (xs : List bank_leaf)
    (h_ne : a.coord_rank ≠ b.coord_rank) :
    canon_order (a :: b :: xs) = canon_order (b :: a :: xs) := by
  simp only [canon_order]
  exact insert_by_rank_comm a b (canon_order xs) h_ne

private theorem insert_by_rank_sorted (x : bank_leaf) (xs : List bank_leaf)
    (hs : is_sorted_rank xs) :
    is_sorted_rank (insert_by_rank x xs) := by
  induction xs with
  | nil => trivial
  | cons y ys ih =>
    simp only [insert_by_rank]
    by_cases hxy : x.coord_rank ≤ y.coord_rank
    · simp only [hxy, ↓reduceIte]
      exact ⟨hxy, hs⟩
    · simp only [hxy, ↓reduceIte]
      cases ys with
      | nil =>
        simp only [insert_by_rank, is_sorted_rank]
        exact ⟨by omega, trivial⟩
      | cons z zs =>
        have hyz : y.coord_rank ≤ z.coord_rank := hs.1
        have hzs : is_sorted_rank (z :: zs) := hs.2
        have h_rec := ih hzs
        simp only [insert_by_rank] at h_rec ⊢
        by_cases hxz : x.coord_rank ≤ z.coord_rank
        · simp only [hxz, ↓reduceIte] at h_rec ⊢
          exact ⟨by omega, h_rec⟩
        · simp only [hxz, ↓reduceIte] at h_rec ⊢
          exact ⟨hyz, h_rec⟩

theorem canon_order_is_sorted (xs : List bank_leaf) :
    is_sorted_rank (canon_order xs) := by
  induction xs with
  | nil => trivial
  | cons x xs ih => exact insert_by_rank_sorted x (canon_order xs) ih

def build_bank_merkle_root {digest : Type}
    (hash_ordered : Nat → List bank_leaf → digest)
    (vacuum_digest : Nat → digest)
    (num_pbits bank_id : Nat)
    (entries : List bank_leaf) : Option digest :=
  if bank_id ≥ num_pbits then
    none
  else if entries.length > merkle_max_children then
    none
  else
    let ordered := canon_order entries
    if has_dup_adjacent ordered then
      none
    else if ordered.isEmpty then
      some (vacuum_digest bank_id)
    else
      some (hash_ordered bank_id ordered)

theorem bank_merkle_rejects_arity_overflow {digest : Type}
    (hash_ordered : Nat → List bank_leaf → digest)
    (vacuum_digest : Nat → digest)
    (num_pbits bank_id : Nat) (entries : List bank_leaf)
    (h_over : entries.length > merkle_max_children) :
    build_bank_merkle_root hash_ordered vacuum_digest num_pbits bank_id entries = none := by
  unfold build_bank_merkle_root
  by_cases hb : bank_id ≥ num_pbits
  · simp [hb]
  · simp [hb, h_over]

theorem bank_merkle_rejects_out_of_range_bank {digest : Type}
    (hash_ordered : Nat → List bank_leaf → digest)
    (vacuum_digest : Nat → digest)
    (num_pbits bank_id : Nat) (entries : List bank_leaf)
    (h_oob : bank_id ≥ num_pbits) :
    build_bank_merkle_root hash_ordered vacuum_digest num_pbits bank_id entries = none := by
  unfold build_bank_merkle_root
  simp [h_oob]

theorem bank_merkle_swap_deterministic {digest : Type}
    (hash_ordered : Nat → List bank_leaf → digest)
    (vacuum_digest : Nat → digest)
    (num_pbits bank_id : Nat) (a b : bank_leaf) (rest : List bank_leaf)
    (h_ne : a.coord_rank ≠ b.coord_rank) :
    build_bank_merkle_root hash_ordered vacuum_digest num_pbits bank_id (a :: b :: rest) =
    build_bank_merkle_root hash_ordered vacuum_digest num_pbits bank_id (b :: a :: rest) := by
  unfold build_bank_merkle_root
  have hlen : (a :: b :: rest).length = (b :: a :: rest).length := rfl
  rw [hlen, canon_order_swap_comm a b rest h_ne]

theorem bank_merkle_tamper_changes_root {digest : Type}
    (hash_ordered : Nat → List bank_leaf → digest)
    (h_inj : ∀ b l1 l2, hash_ordered b l1 = hash_ordered b l2 → l1 = l2)
    (bank_id : Nat) (e : bank_leaf) (delta : pass_h_carrier)
    (h_nz : delta ≠ ⟨0, 0, 0, 0⟩) :
    hash_ordered bank_id [{ e with carrier := pass_h_involution e.carrier delta }] ≠
    hash_ordered bank_id [e] := by
  intro h_eq
  have hl := h_inj bank_id _ _ h_eq
  injection hl with h_head _
  have hc : pass_h_involution e.carrier delta = e.carrier := congrArg bank_leaf.carrier h_head
  apply h_nz
  cases e with | mk r b co car tr ki =>
  cases car with | mk a0 a1 a2 a3 =>
  cases delta with | mk d0 d1 d2 d3 =>
  simp only [pass_h_involution] at hc
  injection hc with h0 h1 h2 h3
  have z0 : d0 = 0 := by
    apply UInt32.eq_of_toBitVec_eq
    have hb := congrArg UInt32.toBitVec h0
    simp only [UInt32.toBitVec_xor] at hb
    have hx := congrArg (fun v => a0.toBitVec ^^^ v) hb
    rw [← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor] at hx
    exact hx
  have z1 : d1 = 0 := by
    apply UInt32.eq_of_toBitVec_eq
    have hb := congrArg UInt32.toBitVec h1
    simp only [UInt32.toBitVec_xor] at hb
    have hx := congrArg (fun v => a1.toBitVec ^^^ v) hb
    rw [← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor] at hx
    exact hx
  have z2 : d2 = 0 := by
    apply UInt32.eq_of_toBitVec_eq
    have hb := congrArg UInt32.toBitVec h2
    simp only [UInt32.toBitVec_xor] at hb
    have hx := congrArg (fun v => a2.toBitVec ^^^ v) hb
    rw [← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor] at hx
    exact hx
  have z3 : d3 = 0 := by
    apply UInt32.eq_of_toBitVec_eq
    have hb := congrArg UInt32.toBitVec h3
    simp only [UInt32.toBitVec_xor] at hb
    have hx := congrArg (fun v => a3.toBitVec ^^^ v) hb
    rw [← BitVec.xor_assoc, BitVec.xor_self, BitVec.zero_xor] at hx
    exact hx
  simp [z0, z1, z2, z3]

theorem pbit_cavity_write_rewind_preserves_merkle {digest : Type}
    (commit : unified_cavity → digest)
    (dp dshell : pass_h_carrier) (dlight dphase : Int) (dgen : UInt64)
    (s : unified_cavity) (h_conf : cavity_confined s) :
    let tr := coupled_cavity_transition dp dshell dlight dphase dgen
    cavity_confined (tr.fwd s) ∧ commit (tr.rev (tr.fwd s)) = commit s := by
  intro tr
  exact ⟨tr.h_preserves_confinement s h_conf, congrArg commit (tr.h_left_inv s)⟩

#print axioms pbit_vault_within_merkle_arity
#print axioms pbit_resident_slab_exact
#print axioms pbit_slab_scale_invariant
#print axioms insert_by_rank_length
#print axioms canon_order_length
#print axioms canon_order_swap_comm
#print axioms canon_order_is_sorted
#print axioms bank_merkle_rejects_arity_overflow
#print axioms bank_merkle_rejects_out_of_range_bank
#print axioms bank_merkle_swap_deterministic
#print axioms bank_merkle_tamper_changes_root
#print axioms pbit_cavity_write_rewind_preserves_merkle

end pbit.merkle_spec
