import Principal "mo:core/Principal";
import Nat "mo:core/Nat";
import Nat64 "mo:core/Nat64";
import Int "mo:core/Int";
import Time "mo:core/Time";
import Runtime "mo:core/Runtime";


persistent actor {
  var run = False; // run swap pool 
  var fee = 0,02; // fee %2
  var ignore_wallet = Principal.fromText("aaaaa-aa"); // ignore wallet for swap pool
  
  type cube = {
    stake_a : Nat;
    stake_b : Nat;
    change_value : Int;
    swap_value : Int;
    swap_fee : Int;
  }; // mini swap pool 
  var change_box : [cube] = [];
  var Aout : Nat = 0; // all done swap.s to thist tranzaction number on token A
  var Bout : Nat = 0; // all done swap.s to thist tranzaction number on token B
  var Afine = [Nat] = []; // done swap.s list transaction on token A
  var Bfine = [Nat] = []; // done swap.s list transaction on token B
  public query func vswap_check(target : Bool, value : Nat) : async (Text) {
    return "test";
  }; // check swap pool information 
  public query func vswap_fee() : async (Int) {
    return fee;
  };
};
