::ARTTP <- {
    ID = "mod_art_contract_teleport",
    Name = "Портал по контракту",
    Version = "1.1.0",
    DefaultPercent = 15,
    MinPercent = 1,
    MaxPercent = 100,
    PercentSetting = null
};

::ARTTP.Hooks <- ::Hooks.register(::ARTTP.ID, ::ARTTP.Version, ::ARTTP.Name);
::ARTTP.Hooks.require(["mod_modern_hooks >= 0.7.0", "mod_msu >= 1.9.0", "mod_reforged >= 0.10.0"]);
::ARTTP.Hooks.queue([">mod_msu", ">mod_reforged"], function()
{
    ::ARTTP.Mod <- ::MSU.Class.Mod(::ARTTP.ID, ::ARTTP.Version, ::ARTTP.Name);
    local page = ::ARTTP.Mod.ModSettings.addPage("PortalSettings", "Стоимость портала");
    ::ARTTP.PercentSetting = page.addRangeSetting("PortalPercent", ::ARTTP.DefaultPercent,
        ::ARTTP.MinPercent, ::ARTTP.MaxPercent, 1, "Цена портала (%)",
        "Доля от гарантированной оплаты контракта, которую нужно заплатить за телепортацию. По умолчанию 15%. Округление вверх до целой кроны.");
    ::include("scripts/mods/art_contract_teleport/portal");
    ::ARTTP.Mod.Keybinds.addSQKeybind("BuyPortal", "ctrl+alt+t", ::MSU.Key.State.World,
        function()
        {
            return ::ARTTP.request(this);
        },
        "Купить портал по контракту", null,
        "На глобальной карте: платная телепортация в город назначения при активной доставке или охране каравана. Цена регулируется в настройках мода (1–100%).");

    ::ARTTP.Hooks.hook("scripts/states/world_state", function(q)
    {
        // Runtime-only UI state. Vanilla serializes world state explicitly; no save format changes.
        q.m.ARTTP_Pending <- null;

        q.onUpdate = @(__original) { function onUpdate()
        {
            ::ARTTP.processPending(this);
            __original();
        }}.onUpdate;

        q.onHide = @(__original) { function onHide()
        {
            this.m.ARTTP_Pending = null;
            __original();
        }}.onHide;

        q.onFinish = @(__original) { function onFinish()
        {
            this.m.ARTTP_Pending = null;
            __original();
        }}.onFinish;
    });
});
