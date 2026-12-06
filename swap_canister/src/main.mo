import Principal "mo:core/Principal";
import Nat "mo:core/Nat";
import Nat64 "mo:core/Nat64";
import Int "mo:core/Int";
import Time "mo:core/Time";
import Runtime "mo:core/Runtime";
import Map "mo:core/Map";

import Ck "ckusdcqckusdt";

persistent actor {

  var run = false; // run swap pool 
  var ignore_wallet = Principal.fromText("aaaaa-aa"); // ignore wallet for swap pool

  type cube = {
    stake_a : Nat; // swap token_a ready on this mempool
    stake_b : Nat; // swap token_b ready on this mempool
    change_value : Nat; // way 1 a == b
    swap_fee : Nat; // swap fee
  }; // mini swap pool 
  var change_box : [cube] = [{
    stake_a = 10;
    stake_b = 10;
    change_value = 1;
    swap_fee = 1;
  }]; // swap pool mempool
  var ig_line_a = 200; // no included blocks A
  var ig_line_b = 300; // no included blocks B
  var noteA = Map.empty<Nat, Text>(); // tranzacion notes A
  var noteB = Map.empty<Nat, Text>(); // tranzacion notes B
  public query func vswap_check() : async ([cube]) {
    return change_box; 
  };
  public func vswap_testA(start : Nat) : async Ck.GetTransactionsResponse {
    let txA = await Ck.getTransactions(#ckUSDC, start, 1);
  }; 
  public func vswap_testB(start : Nat) : async Ck.GetTransactionsResponse {
    let txB = await Ck.getTransactions(#ckUSDT, start, 1);
  };
  public func vswap_swap(start : Nat, get : Text) : async Text {
    if (run == true){
      return "swap is bizzy now, please wait for a while";
    };
    run := true; // start
    if (get == "ckUSDC"){
      let check = Map.get(noteA, Nat.compare, start) else {
        let txA = await Ck.getTransactions(#ckUSDC, start, 1);
        
      };
    };
    if (get == "ckUSDT"){
      let check = Map.get(noteB, Nat.compare, start) else {
        let txB = await Ck.getTransactions(#ckUSDT, start, 1);

      };
    }else{
      run := false; // end 
      return "sing ckUSDC or ckUSDT for swap";
    };
    run := false; // end 
    return "swap is done";
    
  };
};
