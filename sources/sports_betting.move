module sports_betting::sports_betting {
    use sui::coin::{Self, Coin};
    use sui::sui::SUI;
    use sui::balance::{Self, Balance};
    use sui::event;

    const EInvalidOutcome: u64 = 0;
    const EEventNotOpen: u64 = 1;
    const EEventNotResolved: u64 = 2;
    const ENotAdmin: u64 = 3;
    const EInsufficientBalance: u64 = 4;
    const EBetAlreadyClaimed: u64 = 5;
    const EInvalidBetAmount: u64 = 6;
    const EEventAlreadyResolved: u64 = 7;

    const STATUS_OPEN: u8 = 0;
    const STATUS_CLOSED: u8 = 1;
    const STATUS_RESOLVED: u8 = 2;
    const STATUS_CANCELLED: u8 = 3;

    public struct AdminCap has key, store {
        id: UID,
    }

    public struct BettingEvent has key, store {
        id: UID,
        name: vector<u8>,
        team_a: vector<u8>,
        team_b: vector<u8>,
        total_team_a: u64,
        total_team_b: u64,
        total_draw: u64,
        balance: Balance<SUI>,
        status: u8,
        winning_outcome: u8,
        fee_bps: u64,
        fees: Balance<SUI>,
    }

    public struct Bet has key, store {
        id: UID,
        event_id: ID,
        amount: u64,
        outcome: u8,
        claimed: bool,
    }

    public struct EventCreated has copy, drop {
        event_id: ID,
        name: vector<u8>,
        team_a: vector<u8>,
        team_b: vector<u8>,
    }

    public struct BetPlaced has copy, drop {
        bet_id: ID,
        event_id: ID,
        bettor: address,
        amount: u64,
        outcome: u8,
    }

    public struct EventResolved has copy, drop {
        event_id: ID,
        winning_outcome: u8,
    }

    public struct WinningsClaimed has copy, drop {
        bet_id: ID,
        event_id: ID,
        winner: address,
        amount: u64,
    }

    fun init(ctx: &mut TxContext) {
        let admin_cap = AdminCap {
            id: object::new(ctx),
        };
        transfer::transfer(admin_cap, tx_context::sender(ctx));
    }

    public entry fun create_event(
        _admin: &AdminCap,
        name: vector<u8>,
        team_a: vector<u8>,
        team_b: vector<u8>,
        fee_bps: u64,
        ctx: &mut TxContext,
    ) {
        let event_uid = object::new(ctx);
        let event_id = object::uid_to_inner(&event_uid);

        let betting_event = BettingEvent {
            id: event_uid,
            name,
            team_a,
            team_b,
            total_team_a: 0,
            total_team_b: 0,
            total_draw: 0,
            balance: balance::zero(),
            status: STATUS_OPEN,
            winning_outcome: 0,
            fee_bps,
            fees: balance::zero(),
        };

        event::emit(EventCreated {
            event_id,
            name: betting_event.name,
            team_a: betting_event.team_a,
            team_b: betting_event.team_b,
        });

        transfer::share_object(betting_event);
    }

    public entry fun place_bet(
        betting_event: &mut BettingEvent,
        outcome: u8,
        payment: Coin<SUI>,
        ctx: &mut TxContext,
    ) {
        assert!(betting_event.status == STATUS_OPEN, EEventNotOpen);
        assert!(outcome <= 2, EInvalidOutcome);

        let amount = coin::value(&payment);
        assert!(amount > 0, EInvalidBetAmount);

        let payment_balance = coin::into_balance(payment);
        balance::join(&mut betting_event.balance, payment_balance);

        if (outcome == 0) {
            betting_event.total_team_a = betting_event.total_team_a + amount;
        } else if (outcome == 1) {
            betting_event.total_team_b = betting_event.total_team_b + amount;
        } else {
            betting_event.total_draw = betting_event.total_draw + amount;
        };

        let bet_uid = object::new(ctx);
        let bet_id = object::uid_to_inner(&bet_uid);
        let event_id = object::id(betting_event);

        let bet = Bet {
            id: bet_uid,
            event_id,
            amount,
            outcome,
            claimed: false,
        };

        event::emit(BetPlaced {
            bet_id,
            event_id,
            bettor: tx_context::sender(ctx),
            amount,
            outcome,
        });

        transfer::transfer(bet, tx_context::sender(ctx));
    }

    public entry fun close_betting(
        _admin: &AdminCap,
        betting_event: &mut BettingEvent,
    ) {
        assert!(betting_event.status == STATUS_OPEN, EEventNotOpen);
        betting_event.status = STATUS_CLOSED;
    }

    public entry fun resolve_event(
        _admin: &AdminCap,
        betting_event: &mut BettingEvent,
        winning_outcome: u8,
    ) {
        assert!(betting_event.status == STATUS_CLOSED || betting_event.status == STATUS_OPEN, EEventAlreadyResolved);
        assert!(winning_outcome <= 2, EInvalidOutcome);

        betting_event.status = STATUS_RESOLVED;
        betting_event.winning_outcome = winning_outcome;

        let total_pool = balance::value(&betting_event.balance);
        let fee_amount = (total_pool * betting_event.fee_bps) / 10000;
        
        if (fee_amount > 0) {
            let fees = balance::split(&mut betting_event.balance, fee_amount);
            balance::join(&mut betting_event.fees, fees);
        };

        event::emit(EventResolved {
            event_id: object::id(betting_event),
            winning_outcome,
        });
    }

    public entry fun claim_winnings(
        betting_event: &mut BettingEvent,
        bet: &mut Bet,
        ctx: &mut TxContext,
    ) {
        assert!(betting_event.status == STATUS_RESOLVED, EEventNotResolved);
        assert!(bet.event_id == object::id(betting_event), EInvalidOutcome);
        assert!(!bet.claimed, EBetAlreadyClaimed);
        assert!(bet.outcome == betting_event.winning_outcome, EInvalidOutcome);

        let total_pool = balance::value(&betting_event.balance);
        let winning_pool = get_outcome_total(betting_event, betting_event.winning_outcome);
        
        let winnings = if (winning_pool > 0) {
            (bet.amount * total_pool) / winning_pool
        } else {
            0
        };

        assert!(winnings > 0, EInsufficientBalance);
        assert!(balance::value(&betting_event.balance) >= winnings, EInsufficientBalance);

        bet.claimed = true;

        let winnings_balance = balance::split(&mut betting_event.balance, winnings);
        let winnings_coin = coin::from_balance(winnings_balance, ctx);

        event::emit(WinningsClaimed {
            bet_id: object::id(bet),
            event_id: object::id(betting_event),
            winner: tx_context::sender(ctx),
            amount: winnings,
        });

        transfer::public_transfer(winnings_coin, tx_context::sender(ctx));
    }

    public entry fun cancel_event(
        _admin: &AdminCap,
        betting_event: &mut BettingEvent,
    ) {
        assert!(betting_event.status != STATUS_RESOLVED, EEventAlreadyResolved);
        betting_event.status = STATUS_CANCELLED;
    }

    public entry fun claim_refund(
        betting_event: &mut BettingEvent,
        bet: &mut Bet,
        ctx: &mut TxContext,
    ) {
        assert!(betting_event.status == STATUS_CANCELLED, EEventNotResolved);
        assert!(bet.event_id == object::id(betting_event), EInvalidOutcome);
        assert!(!bet.claimed, EBetAlreadyClaimed);

        bet.claimed = true;

        let refund_balance = balance::split(&mut betting_event.balance, bet.amount);
        let refund_coin = coin::from_balance(refund_balance, ctx);

        transfer::public_transfer(refund_coin, tx_context::sender(ctx));
    }

    public entry fun withdraw_fees(
        _admin: &AdminCap,
        betting_event: &mut BettingEvent,
        ctx: &mut TxContext,
    ) {
        let fee_amount = balance::value(&betting_event.fees);
        assert!(fee_amount > 0, EInsufficientBalance);

        let fees_balance = balance::withdraw_all(&mut betting_event.fees);
        let fees_coin = coin::from_balance(fees_balance, ctx);

        transfer::public_transfer(fees_coin, tx_context::sender(ctx));
    }

    public fun get_outcome_total(betting_event: &BettingEvent, outcome: u8): u64 {
        if (outcome == 0) {
            betting_event.total_team_a
        } else if (outcome == 1) {
            betting_event.total_team_b
        } else {
            betting_event.total_draw
        }
    }

    public fun get_total_pool(betting_event: &BettingEvent): u64 {
        balance::value(&betting_event.balance)
    }

    public fun get_event_status(betting_event: &BettingEvent): u8 {
        betting_event.status
    }

    public fun is_winning_bet(betting_event: &BettingEvent, bet: &Bet): bool {
        betting_event.status == STATUS_RESOLVED && 
        bet.outcome == betting_event.winning_outcome &&
        !bet.claimed
    }

    public fun get_bet_info(bet: &Bet): (ID, u64, u8, bool) {
        (bet.event_id, bet.amount, bet.outcome, bet.claimed)
    }

    #[test_only]
    public fun init_for_testing(ctx: &mut TxContext) {
        init(ctx);
    }
}
