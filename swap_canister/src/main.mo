import Principal "mo:core/Principal";
import Nat "mo:core/Nat";
import Nat64 "mo:core/Nat64";
import Int "mo:core/Int";
import Time "mo:core/Time";
import Runtime "mo:core/Runtime";
import Map "mo:core/Map";
import Array "mo:core/Array";

import Ck "ckusdcqckusdt";

persistent actor {

  // Service mode for the swap pool.
  var service_mode = true;

  // Prevents concurrent swap processing.
  var run = false;

  // Principal whose transfers should be ignored.
  var ignore_wallet = Principal.fromText("aaaaa-aa");

  // Base swap percentage: 100 means 100%.
  var swapq = 100;

  // Swap pool counter.
  var oncube = 0;

  type cube = {
    stake_a : Nat;       // Available amount of token A.
    stake_b : Nat;       // Available amount of token B.
    change_value : Nat;  // Exchange-rate multiplier based on 100.
    swap_fee : Nat;      // Swap fee based on 100.
    margin_a : Nat;      // Margin for token A.
    margin_b : Nat;      // Margin for token B.
  };

  // Initial state of the swap pool.
  var change_box : [var cube] = [var {
    stake_a = 800_000;
    stake_b = 1_200_000;
    change_value = 100;
    swap_fee = 1;
    margin_a = 1;
    margin_b = 1;
  }];

  // Minimum block indexes that should be processed.
  var ig_line_a : Nat = 833489;
  var ig_line_b : Nat = 1125054;

  // Maps of processed transaction indexes and their statuses.
  var noteA = Map.empty<Nat, Text>();
  var noteB = Map.empty<Nat, Text>();

  public query func vswap_check() : async ([cube]) {
    Array.fromVarArray(change_box);
  };

  public func vswap_testA(start : Nat) : async Ck.GetTransactionsResponse {
    let txA = await Ck.getTransactions(#ckUSDC, start, 1);
  };

  public func vswap_testB(start : Nat) : async Ck.GetTransactionsResponse {
    let txB = await Ck.getTransactions(#ckUSDT, start, 1);
  };

  public func vswap_swap(start : Nat, target : Text) : async Text {

    if (run == true) {
      return "swap is bizzy now, please wait for a while";
    };

    if (target != "ckUSDC" and target != "ckUSDT") {
      return "sign ckUSDC or ckUSDT for swap";
    };

    run := true;

    if (target == "ckUSDC") {
      let ?check = Map.get(noteA, Nat.compare, start) else {

        if (start < ig_line_a) {
          run := false;
          return "for old pay";
        };

        let txA = await Ck.getTransactions(#ckUSDC, start, 1);
        let infoT = Ck.extractFirstTransactionInfo(txA);

        if (
          infoT.kind == "transfer" and
          infoT.from != ignore_wallet and
          infoT.to == Principal.fromText("ghdhn-riaaa-aaaaa-qh26a-cai") and
          infoT.amount > 0
        ) {
          let fund = infoT.amount * change_box[0].change_value / swapq;

          if (fund <= change_box[0].stake_b) {
            let fee = fund * change_box[0].swap_fee / swapq;
            let toswap = fund - fee;

            try {
              let blockIndex = await Ck.sendTokens(#ckUSDT, infoT.from, toswap);

              let updated : cube = {
                stake_a = change_box[0].stake_a + infoT.amount;
                stake_b = change_box[0].stake_b - fund;
                change_value = change_box[0].change_value;
                swap_fee = change_box[0].swap_fee;
                margin_a = change_box[0].margin_a;
                margin_b = change_box[0].margin_b;
              };

              change_box[0] := updated;
              Map.add(noteA, start, "done");
              run := false;

              return "you swap " # Nat.toText(infoT.amount) #
                " ckUSDC to " # Nat.toText(toswap) # " ckUSDT is done";
            } catch (e) {
              run := false;
              return "SWAP ERROR: plesse try again later, or contact support or start crying on icp forum";
            };

          } else {
            try {
              let blockIndex = await Ck.sendTokens(#ckUSDC, infoT.from, infoT.amount);
              Map.add(noteA, start, "refund");
              run := false;

              return "not enough fund in swap pool start refund";
            } catch (e) {
              run := false;
              return "REFUND ERROR: plesse try again later, or contact support or start crying on icp forum";
            };
          };

        } else {
          run := false;
          return "nice joke bro";
        };

        run := false;
        return "im dont know";
      };
    };

    if (target == "ckUSDT") {
      let ?check = Map.get(noteB, Nat.compare, start) else {

        if (start < ig_line_b) {
          run := false;
          return "for old pay";
        };

        let txB = await Ck.getTransactions(#ckUSDT, start, 1);
        let infoT = Ck.extractFirstTransactionInfo(txB);

        if (
          infoT.kind == "transfer" and
          infoT.from != ignore_wallet and
          infoT.to == Principal.fromText("ghdhn-riaaa-aaaaa-qh26a-cai") and
          infoT.amount > 0
        ) {
          var fund = infoT.amount * change_box[0].change_value / swapq;

          if (change_box[0].change_value > swapq) {
            let ca = change_box[0].change_value - swapq;
            let cb = swapq - ca;
            fund := infoT.amount * cb / swapq;
          } else if (change_box[0].change_value < swapq) {
            let ca = swapq - change_box[0].change_value;
            let cb = swapq + ca;
            fund := infoT.amount * cb / swapq;
          };

          if (fund <= change_box[0].stake_a) {
            let fee = fund * change_box[0].swap_fee / swapq;
            let toswap = fund - fee;

            try {
              Map.add(noteB, start, "done");

              let blockIndex = await Ck.sendTokens(#ckUSDC, infoT.from, toswap);

              let updated : cube = {
                stake_b = change_box[0].stake_b + infoT.amount;
                stake_a = change_box[0].stake_a - fund;
                change_value = change_box[0].change_value;
                swap_fee = change_box[0].swap_fee;
                margin_a = change_box[0].margin_a;
                margin_b = change_box[0].margin_b;
              };

              change_box[0] := updated;
              run := false;

              return "you swap " # Nat.toText(infoT.amount) #
                " ckUSDT to " # Nat.toText(toswap) # " ckUSDC is done";
            } catch (e) {
              run := false;
              return "SWAP ERROR: plesse try again later, or contact support or start crying on icp forum";
            };

          } else {
            try {
              let blockIndex = await Ck.sendTokens(#ckUSDT, infoT.from, infoT.amount);
              Map.add(noteB, start, "refund");
              run := false;

              return "not enough fund in swap pool start refund";
            } catch (e) {
              run := false;
              return "REFUND ERROR: plesse try again later, or contact support or start crying on icp forum";
            };
          };

        } else {
          run := false;
          return "nice joke bro";
        };

        run := false;
        return "im dont know";
      };
    };

    run := false;
    return "swap is done";
  };
};