import Principal "mo:core/Principal";
import Nat "mo:core/Nat";
import Nat64 "mo:core/Nat64";
import Int "mo:core/Int";
import Time "mo:core/Time";
import Runtime "mo:core/Runtime";

import Ck "ckusdcqckusdt";

persistent actor {

  var run = false; // run swap pool 
  var ignore_wallet = Principal.fromText("aaaaa-aa"); // ignore wallet for swap pool

  type cube = {
    stake_a : Nat; // swap token_a ready on this mempool
    stake_b : Nat; // swap token_b ready on this mempool
    change_value : Int; // way 1 a == b
    swap_fee : Int; // swap fee
  }; // mini swap pool 
  var change_box : [cube] = [];
  var Aout : Nat = 0; // all done swap.s to thist tranzaction number on token A
  var Bout : Nat = 0; // all done swap.s to thist tranzaction number on token B
  var Afine : [Nat] = []; // done swap.s list transaction on token A
  var Bfine : [Nat] = []; // done swap.s list transaction on token B

  public query func vswap_check() : async ([cube]) {
    return change_box; 
  };
  public func vswap_test1() : async Ck.GetTransactionsResponse {
    await Ck.getTransactions(#ckUSDC, 0, 5);
  }; 
};
