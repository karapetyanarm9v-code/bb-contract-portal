// Display and gameplay logic for the optional paid portal.
// Uses the native Running state's arrival check and reward dialog.
// Does not grant money, reputation, or completion directly.
// Read the live MSU slider every time a quote is created, including after loading a save.
::ARTTP.getPercent <- function()
{
    local value = ::ARTTP.PercentSetting == null ? ::ARTTP.DefaultPercent : ::ARTTP.PercentSetting.getValue();
    if (typeof value != "integer" && typeof value != "float") return ::ARTTP.DefaultPercent;
    if (value < ::ARTTP.MinPercent) return ::ARTTP.MinPercent;
    if (value > ::ARTTP.MaxPercent) return ::ARTTP.MaxPercent;
    return value.tointeger();
};

::ARTTP.fee <- function(_amount, _percent = null)
{
    local amount = _amount.tointeger();
    if (amount <= 0) return 0;
    local percent = _percent == null ? ::ARTTP.getPercent() : _percent;
    // Round upward to a whole crown without multiplying the entire reward by the percentage.
    return ((amount / 100) * percent + ((amount % 100) * percent + 99) / 100).tointeger();
};

::ARTTP.isWorldReady <- function(_state)
{
    if (::MSU.isNull(_state) || ::MSU.isNull(::World.State) || !::MSU.isEqual(_state, ::World.State))
        return false;
    if (_state.getMenuStack().hasBacksteps() || _state.isInputLocked())
        return false;
    if (_state.getCurrentTown() != null || _state.m.IsGameOver)
        return false;
    if (::MSU.isNull(_state.m.EventScreen) || _state.m.EventScreen.isVisible() || _state.m.EventScreen.isAnimating())
        return false;
    // Global screens in vanilla are accessed through the state's inherited context.
    // Avoid assuming a screen is in m or available in every lifecycle state.
    if ("DialogScreen" in _state && !::MSU.isNull(_state.DialogScreen)
        && (_state.DialogScreen.isVisible() || _state.DialogScreen.isAnimating()))
        return false;
    if ("LoadingScreen" in _state && !::MSU.isNull(_state.LoadingScreen)
        && (_state.LoadingScreen.isVisible() || _state.LoadingScreen.isAnimating()))
        return false;
    return true;
};

::ARTTP.quote <- function(_state)
{
    local out = { OK = false, Message = "", Contract = null, Destination = null,
        Caravan = null, Total = 0, Fee = 0, Percent = 0 };
    if (!::ARTTP.isWorldReady(_state))
    {
        out.Message = "Портал можно использовать только на глобальной карте.";
        return out;
    }
    local player = _state.getPlayer();
    if (::MSU.isNull(player) || !player.isAlive() || player.isInCombat() || ::World.Assets.isCamping())
    {
        out.Message = "Портал недоступен в бою или во время стоянки лагерем.";
        return out;
    }
    local c = ::World.Contracts.getActiveContract();
    if (::MSU.isNull(c) || !c.isActive())
    {
        out.Message = "Сначала возьмите контракт на доставку груза или сопровождение каравана.";
        return out;
    }
    local kind = c.getType();
    if (kind != "contract.deliver_item" && kind != "contract.escort_caravan")
    {
        out.Message = "Портал доступен только для доставки груза/посылки и сопровождения каравана.";
        return out;
    }
    local state = c.getActiveState();
    if (state == null || state.ID != "Running" || c.getActiveScreen() != null)
    {
        out.Message = "Завершите текущий диалог или этап контракта, затем воспользуйтесь порталом.";
        return out;
    }
    if (c.m.Flags.has("ARTTP_Used") && c.m.Flags.get("ARTTP_Used"))
    {
        out.Message = "Для этого контракта портал уже был использован.";
        return out;
    }
    if (!("Destination" in c.m) || ::MSU.isNull(c.m.Destination)
        || !c.m.Destination.isAlive() || !c.isValid())
    {
        out.Message = "Город назначения больше недоступен.";
        return out;
    }
    local dest = c.m.Destination;
    if (c.isPlayerAt(dest))
    {
        out.Message = "Вы уже находитесь у города назначения.";
        return out;
    }
    if (kind == "contract.deliver_item" && c.m.Flags.has("IsStolenByThieves") && c.m.Flags.get("IsStolenByThieves"))
    {
        out.Message = "Сначала верните украденный груз. Портал не заменяет выполнение этого этапа.";
        return out;
    }
    if (kind == "contract.escort_caravan")
    {
        local car = c.m.Caravan;
        if (::MSU.isNull(car) || !car.isAlive() || car.isInCombat() || car.getTroops().len() == 0
            || (c.m.Flags.has("IsFleeing") && c.m.Flags.get("IsFleeing")))
        {
            out.Message = "Караван недоступен, уничтожен или находится в бою.";
            return out;
        }
        local escorted = _state.getEscortedEntity();
        if (::MSU.isNull(escorted) || escorted.getID() != car.getID())
        {
            out.Message = "Сначала присоединитесь к каравану.";
            return out;
        }
        out.Caravan = car;
    }
    local payment = c.getPayment();
    // Base agreed reward displayed by vanilla as %reward% (advance + completion).
    // Per-enemy contingent bounties are not guaranteed and are excluded.
    local total = (payment.getInAdvance() + payment.getOnCompletion()).tointeger();
    local percent = ::ARTTP.getPercent();
    local fee = ::ARTTP.fee(total, percent);
    if (fee <= 0)
    {
        out.Message = "У контракта нет гарантированной денежной оплаты.";
        return out;
    }
    if (::World.Assets.getMoney() < fee)
    {
        out.Message = "Недостаточно крон: нужен взнос " + fee + ", у вас " + ::World.Assets.getMoney() + ".";
        return out;
    }
    out.OK = true;
    out.Contract = c;
    out.Destination = dest;
    out.Total = total;
    out.Fee = fee;
    out.Percent = percent;
    return out;
};

::ARTTP.notify <- function(_state, _message)
{
    if (!::ARTTP.isWorldReady(_state)) return;
    _state.showDialogPopup("Портал по контракту", _message, null, null, true);
};

::ARTTP.request <- function(_state)
{
    // Do not open a dialog over another dialog, a tactical scene, town or inventory.
    if (!::ARTTP.isWorldReady(_state) || _state.m.ARTTP_Pending != null) return false;
    local offer = ::ARTTP.quote(_state);
    if (!offer.OK)
    {
        ::ARTTP.notify(_state, offer.Message);
        return true;
    }

    local ticket = {
        ContractID = offer.Contract.getID(),
        DestinationID = offer.Destination.getID(),
        Fee = offer.Fee,
        Percent = offer.Percent
    };
    local worldState = _state;
    local text = "Город назначения: " + offer.Destination.getName() + ".\n\n"
        + "Оплата контракта: " + offer.Total + " крон.\n"
        + "Цена портала (" + offer.Percent + "%): " + offer.Fee + " крон.\n"
        + "Останется в казне: " + (::World.Assets.getMoney() - offer.Fee) + " крон.\n\n"
        + (offer.Caravan == null ? "Отряд и доставляемый груз будут перенесены в город." : "Отряд и весь сопровождаемый караван будут перенесены в город.")
        + " Обычный диалог сдачи контракта и расчёт награды сохраняются.\n\nКупить портал?";

    // Wait until vanilla closes its dialog and returns to the world map.
    _state.showDialogPopup("Портал по контракту", text,
        function()
        {
            if (!::MSU.isNull(::World.State) && ::MSU.isEqual(::World.State, worldState))
                worldState.m.ARTTP_Pending = ticket;
        },
        function() {}, false);
    return true;
};

::ARTTP.processPending <- function(_state)
{
    local ticket = _state.m.ARTTP_Pending;
    if (ticket == null || !::ARTTP.isWorldReady(_state)) return false;
    // Consume on first attempt, even if the contract or funds have changed.
    _state.m.ARTTP_Pending = null;
    local quote = ::ARTTP.quote(_state);
    if (!quote.OK)
    {
        ::ARTTP.notify(_state, quote.Message);
        return false;
    }
    if (ticket.ContractID != quote.Contract.getID()
        || ticket.DestinationID != quote.Destination.getID()
        || ticket.Fee != quote.Fee
        || ticket.Percent != quote.Percent)
    {
        ::ARTTP.notify(_state, "Условия контракта изменились. Деньги не списаны. Запросите портал снова.");
        return false;
    }

    local c = quote.Contract;
    local player = _state.getPlayer();
    local car = quote.Caravan;
    local destPos = quote.Destination.getPos();
    local playerPos = player.getPos();
    local oldPlayerPath = player.getPath();
    local oldPlayerTarget = ::MSU.getField(player, "Destination");
    local carPos = car == null ? null : car.getPos();
    local oldCarPath = car == null ? null : car.getPath();
    local oldCarTarget = car == null ? null : ::MSU.getField(car, "Destination");
    local oldAutoEnter = _state.m.AutoEnterLocation;
    local oldAutoAttack = _state.m.AutoAttack;
    local fundsBefore = ::World.Assets.getMoney();

    // Move both entities before normal contract update. The escort update first synchronizes
    // the player with the live caravan; moving the player alone would not work.
    try
    {
        _state.m.AutoEnterLocation = null;
        _state.m.AutoAttack = null;
        player.setPath(null);
        player.setDestination(null);
        if (car != null)
        {
            car.setPath(null);
            car.setDestination(null);
            car.setPos(destPos);
            player.setPos(car.getPos());
        }
        else
        {
            player.setPos(destPos);
        }

        if (!c.isPlayerAt(quote.Destination))
            throw "Player did not reach destination";

        ::World.Assets.addMoney(-quote.Fee);
        c.m.Flags.set("ARTTP_Used", true);
    }
    catch (e)
    {
        // Restore the original position, path and money if the move/payment failed.
        player.setPos(playerPos);
        player.setPath(oldPlayerPath);
        player.setDestination(oldPlayerTarget);
        if (car != null)
        {
            car.setPos(carPos);
            car.setPath(oldCarPath);
            car.setDestination(oldCarTarget);
        }
        _state.m.AutoEnterLocation = oldAutoEnter;
        _state.m.AutoAttack = oldAutoAttack;
        ::World.Assets.setMoney(fundsBefore);
        c.m.Flags.set("ARTTP_Used", false);
        ::logWarning("[ARTTP] Portal failed: " + e);
        ::ARTTP.notify(_state, "Портал не сработал. Кроны возвращены.");
        return false;
    }

    _state.updateTopbarAssets();
    ::World.getCamera().moveTo(player);

    // Native arrival logic chooses Success/Success2/special delivery dialogue;
    // keeps the original contract reward, relations, events, and cleanup.
    ::World.Contracts.update(true);
    return true;
};
