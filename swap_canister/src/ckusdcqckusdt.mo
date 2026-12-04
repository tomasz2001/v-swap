import Principal "mo:core/Principal";
import Nat "mo:core/Nat";
import Nat64 "mo:core/Nat64";
import Int "mo:core/Int";
import Time "mo:core/Time";
import Runtime "mo:core/Runtime";

module {

  public type Token = {
    #ckUSDC;
    #ckUSDT;
  };

  public type Account = {
    owner : Principal;
    subaccount : ?Blob;
  };

  public type TransferArg = {
    from_subaccount : ?Blob;
    to : Account;
    amount : Nat;
    fee : ?Nat;
    memo : ?Blob;
    created_at_time : ?Nat64;
  };

  public type TransferError = {
    #BadFee : { expected_fee : Nat };
    #BadBurn : { min_burn_amount : Nat };
    #InsufficientFunds : { balance : Nat };
    #TooOld;
    #CreatedInFuture : { ledger_time : Nat64 };
    #Duplicate : { duplicate_of : Nat };
    #TemporarilyUnavailable;
    #GenericError : { error_code : Nat; message : Text };
  };

  type LedgerActor = actor {
    icrc1_balance_of : shared query (Account) -> async Nat;
    icrc1_transfer : shared (TransferArg) -> async { #Ok : Nat; #Err : TransferError };
    icrc1_fee : shared query () -> async Nat;
  };

  // Argumenty zapytania o historię transakcji na podstawie dokumentacji
  public type GetAccountTransactionsArgs = {
    account : Account;
    max_results : Nat;
    start : ?Nat;
  };

  // Zwraca referencję do oficjalnego kanistra rejestru (ledger) na mainnecie
  func getLedger(token : Token) : LedgerActor {
    switch (token) {
      case (#ckUSDC) { actor ("xevnm-gaaaa-aaaar-qafnq-cai") : LedgerActor };
      case (#ckUSDT) { actor ("cngnf-vqaaa-aaaar-qag4q-cai") : LedgerActor };
    };
  };

  /// Sprawdza saldo podanego konta (np. Principal głównego kanistra)
  public func getBalance(token : Token, who : Principal) : async Nat {
    let ledger = getLedger(token);
    await ledger.icrc1_balance_of({
      owner = who;
      subaccount = null;
    });
  };

  /// Wysyła tokeny z domyślnego konta kanistra wywołującego
  public func sendTokens(token : Token, to : Principal, amount : Nat) : async Nat {
    let ledger = getLedger(token);
    let fee = await ledger.icrc1_fee();
    let now = Nat64.fromNat(Int.abs(Time.now()));

    let result = await ledger.icrc1_transfer({
      from_subaccount = null;
      to = { owner = to; subaccount = null };
      amount = amount;
      fee = ?fee;
      memo = null;
      created_at_time = ?now;
    });

    switch (result) {
      case (#Ok(blockIndex)) { blockIndex };
      case (#Err(#InsufficientFunds({ balance }))) {
        Runtime.trap("Niewystarczające środki. Saldo: " # Nat.toText(balance))
      };
      case (#Err(#BadFee({ expected_fee }))) {
        Runtime.trap("Błędna opłata. Oczekiwano: " # Nat.toText(expected_fee))
      };
      case (#Err(_)) {
        Runtime.trap("Transfer nie powiódł się")
      };
    };
  };

  /// Pobiera ostatnie transakcje konta z kanistra indeksującego.
  /// UWAGA: Podmień typ zwracany `Any` na dokładny typ z pliku .did kanistra indeksującego.
  public func getRecentTransactions<system>(
    indexCanisterId : Text,
    who : Principal,
    maxResults : Nat,
    start : ?Nat
  ) : async Any {
    let indexActor = actor (indexCanisterId) : actor {
      get_account_transactions : shared query (GetAccountTransactionsArgs) -> async Any;
    };

    await indexActor.get_account_transactions({
      account = { owner = who; subaccount = null };
      max_results = maxResults;
      start = start;
    });
  };

};