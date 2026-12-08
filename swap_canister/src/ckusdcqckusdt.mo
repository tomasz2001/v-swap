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

  // --- Podstawowe typy z pliku .did ---
  public type BlockIndex = Nat;
  public type Subaccount = Blob;
  public type Timestamp = Nat64;
  public type Tokens = Nat;
  public type TxIndex = Nat;

  public type Account = {
    owner : Principal;
    subaccount : ?Subaccount;
  };

  public type TransferArg = {
    from_subaccount : ?Subaccount;
    to : Account;
    amount : Tokens;
    fee : ?Tokens;
    memo : ?Blob;
    created_at_time : ?Timestamp;
  };
  public type TransactionInfo = {
    kind : Text;
    from : Principal;
    to : Principal;
    amount : Nat;
  };
  public type TransferError = {
    #BadFee : { expected_fee : Tokens };
    #BadBurn : { min_burn_amount : Tokens };
    #InsufficientFunds : { balance : Tokens };
    #TooOld;
    #CreatedInFuture : { ledger_time : Timestamp };
    #TemporarilyUnavailable;
    #Duplicate : { duplicate_of : BlockIndex };
    #GenericError : { error_code : Nat; message : Text };
  };

  public type TransferResult = {
    #Ok : BlockIndex;
    #Err : TransferError;
  };

  // --- Typy dla get_transactions ---
  public type GetTransactionsRequest = {
    start : TxIndex;
    length : Nat;
  };

  public type Approve = {
    fee : ?Nat;
    from : Account;
    memo : ?Blob;
    created_at_time : ?Timestamp;
    amount : Nat;
    expected_allowance : ?Nat;
    expires_at : ?Timestamp;
    spender : Account;
  };

  public type FeeCollector = {
    caller : ?Principal;
    fee_collector : ?Account;
    ts : ?Nat64;
    mthd : ?Text;
  };

  public type Burn = {
    from : Account;
    memo : ?Blob;
    created_at_time : ?Timestamp;
    amount : Nat;
    spender : ?Account;
    fee : ?Nat;
  };

  public type Mint = {
    to : Account;
    memo : ?Blob;
    created_at_time : ?Timestamp;
    amount : Nat;
    fee : ?Nat;
  };

  public type Transfer = {
    to : Account;
    fee : ?Nat;
    from : Account;
    memo : ?Blob;
    created_at_time : ?Timestamp;
    amount : Nat;
    spender : ?Account;
  };

  public type Transaction = {
    burn : ?Burn;
    kind : Text;
    mint : ?Mint;
    approve : ?Approve;
    fee_collector : ?FeeCollector;
    timestamp : Timestamp;
    transfer : ?Transfer;
  };

  public type TransactionRange = {
    transactions : [Transaction];
  };

  public type QueryArchiveFn = shared query GetTransactionsRequest -> async TransactionRange;

  public type ArchivedTransaction = {
    start : TxIndex;
    length : Nat;
    callback : QueryArchiveFn;
  };

  public type GetTransactionsResponse = {
    log_length : Nat;
    transactions : [Transaction];
    first_index : TxIndex;
    archived_transactions : [ArchivedTransaction];
  };

  // --- Typy dla ICRC-3 (icrc3_get_blocks) ---
  public type GetBlocksArgs = {
    start : BlockIndex;
    length : Nat;
  };

  public type ICRC3Value = {
    #Blob : Blob;
    #Text : Text;
    #Nat : Nat;
    #Int : Int;
    #Array : [ICRC3Value];
    #Map : [(Text, ICRC3Value)];
  };

  public type GetBlocksResult = {
    log_length : Nat;
    blocks : [{ id : Nat; block : ICRC3Value }];
    archived_blocks : [{
      args : [GetBlocksArgs];
      callback : shared query [GetBlocksArgs] -> async GetBlocksResult;
    }];
  };

  // --- Typy dla ICRC-106 (icrc106_get_index_principal) ---
  public type GetIndexPrincipalError = {
    #IndexPrincipalNotSet;
    #GenericError : { error_code : Nat; description : Text };
  };

  public type GetIndexPrincipalResult = {
    #Ok : Principal;
    #Err : GetIndexPrincipalError;
  };

  // --- Interfejs aktora rejestru ---
  type LedgerActor = actor {
    icrc1_balance_of : shared query Account -> async Tokens;
    icrc1_transfer : shared TransferArg -> async TransferResult;
    icrc1_fee : shared query () -> async Tokens;
    get_transactions : shared query GetTransactionsRequest -> async GetTransactionsResponse;
    icrc3_get_blocks : shared query [GetBlocksArgs] -> async GetBlocksResult;
    icrc106_get_index_principal : shared query () -> async GetIndexPrincipalResult;
  };

  // Referencje do oficjalnych kanistrów na mainnecie
  func getLedger(token : Token) : LedgerActor {
    switch (token) {
      case (#ckUSDC) { actor ("xevnm-gaaaa-aaaar-qafnq-cai") : LedgerActor };
      case (#ckUSDT) { actor ("cngnf-vqaaa-aaaar-qag4q-cai") : LedgerActor };
    };
  };

  // --- Publiczne funkcje biblioteki ---

  /// Sprawdza saldo podanego konta (np. Principal głównego kanistra)
  public func getBalance(token : Token, who : Principal) : async Tokens {
    let ledger = getLedger(token);
    await ledger.icrc1_balance_of({
      owner = who;
      subaccount = null;
    });
  };

  /// Wysyła tokeny z domyślnego konta kanistra wywołującego
  public func sendTokens(token : Token, to : Principal, amount : Tokens) : async BlockIndex {
    let ledger = getLedger(token);
    let fee : Nat = await ledger.icrc1_fee();
    let now = Nat64.fromNat(Int.abs(Time.now()));

    let netAmount : Nat = amount - fee;

    let result = await ledger.icrc1_transfer({
        from_subaccount = null;
        to = { owner = to; subaccount = null };
        amount = netAmount;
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

  /// Pobiera transakcje z podanego zakresu indeksów
  public func getTransactions(token : Token, start : TxIndex, length : Nat) : async GetTransactionsResponse {
    let ledger = getLedger(token);
    await ledger.get_transactions({
      start = start;
      length = length;
    });
  };

  /// Pobiera ostatnie N transakcji z końca rejestru
  public func getRecentTransactions(token : Token, count : Nat) : async GetTransactionsResponse {
    let ledger = getLedger(token);
    // Najpierw sprawdzamy długość logu (log_length)
    let probe = await ledger.get_transactions({ start = 0; length = 0 });
    let total = probe.log_length;
    let startIdx : Nat = if (total > count) { total - count } else { 0 };

    await ledger.get_transactions({
      start = startIdx;
      length = count;
    });
  };

  /// Pobiera surowe bloki zgodnie ze standardem ICRC-3
  public func getBlocks(token : Token, start : BlockIndex, length : Nat) : async GetBlocksResult {
    let ledger = getLedger(token);
    await ledger.icrc3_get_blocks([{ start = start; length = length }]);
  };

  /// Pobiera Principal powiązanego kanistra indeksującego
  public func getIndexPrincipal(token : Token) : async GetIndexPrincipalResult {
    let ledger = getLedger(token);
    await ledger.icrc106_get_index_principal();
  };

  
 public func extractFirstTransactionInfo(response : GetTransactionsResponse) : TransactionInfo {
  let emptyPrincipal = Principal.fromText("aaaaa-aa");
  let emptyInfo : TransactionInfo = {
    kind = "";
    from = emptyPrincipal;
    to = emptyPrincipal;
    amount = 0;
  };

  if (response.transactions.size() == 0) {
    return emptyInfo;
  };

  let tx = response.transactions[0];

  switch (tx.kind) {
    case ("transfer") {
      switch (tx.transfer) {
        case (?t) {
          {
            kind = tx.kind;
            from = t.from.owner;
            to = t.to.owner;
            amount = t.amount;
          };
        };
        case null {
          { kind = tx.kind; from = emptyPrincipal; to = emptyPrincipal; amount = 0 };
        };
      };
    };
    case ("mint") {
      switch (tx.mint) {
        case (?m) {
          {
            kind = tx.kind;
            from = emptyPrincipal;
            to = m.to.owner;
            amount = m.amount;
          };
        };
        case null {
          { kind = tx.kind; from = emptyPrincipal; to = emptyPrincipal; amount = 0 };
        };
      };
    };
    case ("burn") {
      switch (tx.burn) {
        case (?b) {
          {
            kind = tx.kind;
            from = b.from.owner;
            to = emptyPrincipal;
            amount = b.amount;
          };
        };
        case null {
          { kind = tx.kind; from = emptyPrincipal; to = emptyPrincipal; amount = 0 };
        };
      };
    };
    case (_) {
      { kind = tx.kind; from = emptyPrincipal; to = emptyPrincipal; amount = 0 };
    };
  };
};
};

