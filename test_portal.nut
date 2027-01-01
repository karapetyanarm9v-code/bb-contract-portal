::ARTTP <- { DefaultPercent = 15, MinPercent = 1, MaxPercent = 100, PercentSetting = { Value = 15, getValue = function(){return this.Value;} } };
::WeakTableRef <- class
{
    Target = null;
    constructor(t) { this.Target = t; }
    function get() { return this.Target; }
    function _get(k) {
        local v = this.Target[k];
        return typeof v == "function" ? v.bindenv(this.Target) : v;
    }
}
::MSU <- {
    isNull = @(x) x == null, getField = @(x,k) x.m[k],
    isEqual = function(_1,_2) {
        if (_1 instanceof ::WeakTableRef) _1 = _1.get();
        if (_2 instanceof ::WeakTableRef) _2 = _2.get();
        return _1 == _2;
    }
};
::logWarning <- @(s) print(s + "\n");
dofile("mod/scripts/mods/art_contract_teleport/portal.nut");

local tests = 0;
function check(v, msg)
{
    if (!v) throw "FAIL: " + msg;
    tests++;
    print("PASS " + msg + "\n");
}

function makeEntity(id, pos)
{
    return {
        ID = id, Pos = pos, Path = "old path", m = { Destination = 200 },
        Alive = true, Combat = false, CannotMove = false, Troops = ["donkey"],
        getID = function(){ return this.ID; },
        getName = function(){ return "Город"; },
        isAlive = function(){ return this.Alive; },
        isInCombat = function(){ return this.Combat; },
        getTroops = function(){ return this.Troops; },
        getPos = function(){ return this.Pos; },
        setPos = function(x){ if (this.CannotMove && x == 100) throw "Mock move failure"; this.Pos = x; },
        getPath = function(){ return this.Path; },
        setPath = function(x){ this.Path = x; },
        setDestination = function(x){ this.m.Destination = x; }
    };
}
function makeFlags()
{
    return {
        Data = {},
        has = function(k){ return k in this.Data; },
        get = function(k){ return this.Data[k]; },
        set = function(k,v){ this.Data[k] <- v; }
    };
}
function makeScreen()
{
    return {
        Visible = false, Animating = false,
        isVisible = function(){ return this.Visible; },
        isAnimating = function(){ return this.Animating; }
    };
}
function setup(kind = "contract.deliver_item", money = 500)
{
    local p = makeEntity(1,0), dest = makeEntity(2,100), car = makeEntity(3,10);
    local contract = {
        ID = 9, Type = kind, Active = true, Valid = true, State = { ID = "Running" },
        ActiveScreen = null,
        Payment = { getInAdvance = @() 200, getOnCompletion = @() 800 },
        m = { Destination = dest, Caravan = car, Flags = makeFlags() },
        getID = function(){ return this.ID; },
        getType = function(){ return this.Type; },
        isActive = function(){ return this.Active; },
        isValid = function(){ return this.Valid; },
        getActiveState = function(){ return this.State; },
        getActiveScreen = function(){ return this.ActiveScreen; },
        getPayment = function(){ return this.Payment; },
        isPlayerAt = function(d){return ::World.State.getPlayer().getPos()==d.getPos();}
    };
    local worldState = {
        Player = p, Town = null, Escorted = kind == "contract.escort_caravan" ? car : null,
        DialogScreen = makeScreen(), LoadingScreen = makeScreen(),
        MenuStack = { Blocked = false, hasBacksteps = function(){ return this.Blocked; } },
        m = { IsGameOver = false, EventScreen = makeScreen(), ARTTP_Pending = null, AutoEnterLocation = 88, AutoAttack = 77 },
        Locked = false, Updates = 0, Dialog = null, Ok = null, Cancel = null,
        getMenuStack = function(){ return this.MenuStack; },
        isInputLocked = function(){ return this.Locked; },
        getCurrentTown = function(){ return this.Town; },
        getPlayer = function(){ return this.Player; },
        getEscortedEntity = function(){ return this.Escorted; },
        updateTopbarAssets = function(){this.Updates++;},
        showDialogPopup = function(t,m,ok,cancel,mono){this.Dialog = m; this.Ok=ok; this.Cancel=cancel; this.MenuStack.Blocked=true;this.DialogScreen.Visible=true;},
        closeDialog = function(){this.MenuStack.Blocked=false;this.DialogScreen.Visible=false;}
    };
    if ("World" in getroottable()) delete ::World;
    ::World <- {
        State = worldState,
        Assets = {
            Money = money, Camp = false,
            getMoney = function(){return this.Money;},
            addMoney = function(x){this.Money+=x;},
            setMoney = function(x){this.Money=x;},
            isCamping = function(){return this.Camp;}
        },
        Contracts = {
            Active = contract, UpdateCount = 0,
            getActiveContract = function(){return this.Active;},
            update = function(force)
            {
                if (!force) throw "arrival must force native update";
                this.UpdateCount++;
                if (this.Active.getType()=="contract.escort_caravan")
                    ::World.State.Player.setPos(this.Active.m.Caravan.getPos());
                if (this.Active.isPlayerAt(this.Active.m.Destination))
                    this.Active.ActiveScreen = "Native Success";
            }
        },
        Camera = { moveTo = function(p){} },
        getCamera = function(){return this.Camera;}
    };
    return contract;
}

function confirm()
{
    local s=::World.State, cb=s.Ok;
    cb();
    // Pending must not execute while modal remains.
    check(!::ARTTP.processPending(s),"waits for dialog closure");
    s.closeDialog();
    return ::ARTTP.processPending(s);
}
check(::ARTTP.fee(1000)==150,"exact 15 percent");
check(::ARTTP.fee(125)==19,"round up crowns");
check(::ARTTP.fee(0)==0,"no zero-fee portal");
::ARTTP.PercentSetting.Value = 1;
check(::ARTTP.getPercent()==1 && ::ARTTP.fee(1000)==10,"minimum 1 percent");
::ARTTP.PercentSetting.Value = 100;
check(::ARTTP.getPercent()==100 && ::ARTTP.fee(1000)==1000,"maximum 100 percent");
::ARTTP.PercentSetting.Value = 27;
check(::ARTTP.fee(110)==30,"custom percentage rounded upward");
::ARTTP.PercentSetting.Value = -5;
check(::ARTTP.getPercent()==1,"minimum clamp");
::ARTTP.PercentSetting.Value = 500;
check(::ARTTP.getPercent()==100,"maximum clamp");
::ARTTP.PercentSetting.Value = "invalid";
check(::ARTTP.getPercent()==15,"invalid setting falls back to default");
::ARTTP.PercentSetting.Value = 15;

local c=setup();
check(::ARTTP.request(::World.State),"delivery popup");
check(::World.Assets.getMoney()==500,"no payment before confirmation");
check(confirm(),"delivery teleport");
check(::World.State.Player.Pos==100,"delivery destination");
check(::World.Assets.getMoney()==350,"delivery single exact payment");
check(::World.Contracts.UpdateCount==1 && c.ActiveScreen=="Native Success","delivery native arrival");
check(!::ARTTP.processPending(::World.State),"no double consumption");

c=setup("contract.escort_caravan");
check(::ARTTP.request(::World.State),"caravan popup");
check(confirm(),"caravan teleport");
check(::World.State.Player.Pos==100 && c.m.Caravan.Pos==100,"caravan and player moved together");
check(::World.Assets.getMoney()==350 && ::World.Contracts.UpdateCount==1,"caravan paid once and native arrival");

setup("contract.deliver_item",149);
check(!::ARTTP.quote(::World.State).OK,"insufficient funds");
check(::World.Assets.getMoney()==149,"no charge if insufficient");

c=setup("contract.deliver_item");
::ARTTP.request(::World.State);
::World.State.Cancel();
::World.State.closeDialog();
check(!::ARTTP.processPending(::World.State) && ::World.Assets.getMoney()==500,"cancel no charge");

c=setup("contract.deliver_item");
::ARTTP.request(::World.State);
::World.Assets.Money=0;
check(!confirm(),"revalidate money after confirmation");
check(::World.State.Player.Pos==0 && ::World.Assets.getMoney()==0,"no movement or charge at changed balance");

c=setup(); ::ARTTP.request(::World.State);c.ID=10;
check(!confirm(),"revalidate contract ID");
check(::World.Assets.getMoney()==500,"no charge on changed contract");

c=setup("contract.escort_caravan");
c.m.Caravan.CannotMove=true;
::ARTTP.request(::World.State);
check(!confirm(),"move error handled");
check(::World.Assets.getMoney()==500 && ::World.State.Player.Pos==0 && c.m.Caravan.Pos==10,"rollback move and money");

c=setup(); c.m.Flags.set("IsStolenByThieves",true);
check(!::ARTTP.quote(::World.State).OK,"stolen goods block");
c=setup("contract.escort_caravan"); c.m.Caravan.Combat=true;
check(!::ARTTP.quote(::World.State).OK,"combat blocks caravan");
c=setup("contract.escort_caravan"); c.State.ID="Running_Prisoner";
check(!::ARTTP.quote(::World.State).OK,"special stage blocked");
c=setup("contract.patrol");
check(!::ARTTP.quote(::World.State).OK,"unrelated contract blocked");
c=setup(); c.m.Flags.set("ARTTP_Used",true);
check(!::ARTTP.quote(::World.State).OK,"persistent used flag");

c=setup(); ::World.State.Town="town";
check(!::ARTTP.request(::World.State),"no popup from town");
c=setup(); ::World.State.MenuStack.Blocked=true;
check(!::ARTTP.request(::World.State),"no popup over menu");

// Actual world_state.onInit assigns World.State = WeakTableRef(this).
// Simulate different identities for the live table and its wrapper.
c=setup();
local live = ::World.State;
::World.State = ::WeakTableRef(live);
check(live != ::World.State, "live state and weak reference differ by raw identity");
check(::ARTTP.request(live), "world hotkey recognizes wrapped world state");
check(live.Dialog != null, "purchase dialog shown for wrapped state");
live.Ok();
check(live.m.ARTTP_Pending != null, "confirmation recognizes wrapped world state");
live.closeDialog();
check(::ARTTP.processPending(live), "confirmed wrapped-state portal executes");
check(::World.Assets.getMoney()==350, "wrapped-state portal exact fee");

c=setup();
live = ::World.State;
::World.State = ::WeakTableRef({});
check(!::ARTTP.request(live), "stale world still rejected");

// New slider behavior with the real purchase functions.
::ARTTP.PercentSetting.Value = 25;
c=setup();
local q=::ARTTP.quote(::World.State);
check(q.OK && q.Fee==250 && q.Percent==25,"live slider changes quote");
check(::ARTTP.request(::World.State),"custom percentage dialog opens");
check(::World.State.Dialog.find("25%")!=null,"dialog displays configured percentage");
check(confirm(),"custom fee purchase succeeds");
check(::World.Assets.getMoney()==250,"custom fee charged exactly once");
c=setup(); ::ARTTP.PercentSetting.Value=20; ::ARTTP.request(::World.State);
::ARTTP.PercentSetting.Value=30;
check(!confirm(),"rate change invalidates pending purchase");
check(::World.Assets.getMoney()==500 && ::World.State.Player.Pos==0,"rate change charges nothing");
c=setup(); c.Payment.getInAdvance=@() 0; c.Payment.getOnCompletion=@() 1;
::ARTTP.PercentSetting.Value=1; ::ARTTP.request(::World.State);
::ARTTP.PercentSetting.Value=2;
check(!confirm(),"rate change rejected even when rounded cost unchanged");
check(::World.Assets.getMoney()==500,"unchanged rounded fee still requires new quote");
::ARTTP.PercentSetting.Value=15;
print("All "+tests+" checks passed.\n");
