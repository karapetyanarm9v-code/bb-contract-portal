::Hooks <- {
    Queued = null, ModHook = null, Requirements = null,
    register = function(id, version, name)
    {
        if(id != "mod_art_contract_teleport") throw "id";
        return {
            require = function(requirements){::Hooks.Requirements=requirements;},
            queue = function(order,callback){::Hooks.Queued=callback;},
            hook = function(path,callback){
                if(path!="scripts/states/world_state") throw "hook path";
                ::Hooks.ModHook=callback;
            }
        };
    }
};
::MSU <- {
    Key = { State = { World = 2 } },
    Class = {
        Mod = function(id, version, name){
            if(version != "1.1.0") throw "version";
            return {ModSettings = { addPage = function(id, title){
                if(id != "PortalSettings") throw "settings page";
                return {addRangeSetting=function(id, value, min, max, step, name, description){
                    if(id != "PortalPercent" || value!=15 || min!=1 || max!=100 || step!=1) throw "range setting";
                    ::SettingRegistered <- true;
                    return { Value=value, getValue=function(){return this.Value;} };
                }};
            }}, Keybinds = {
                addSQKeybind = function(id, keys, state, cb, label, ks, description){
                    if (keys!="ctrl+alt+t" || state!=2) throw "key registration";
                    ::KeyRegistered <- true;
                }
            }};
        }
    }
};
::include <- function(path){dofile("mod/"+path+".nut");};
dofile("mod/scripts/!mods_preload/mod_art_contract_teleport.nut");
if(::Hooks.Requirements.len()!=3 || ::Hooks.Queued==null) throw "dependency queue";
::Hooks.Queued();
local q = {m={},onUpdate=null,onHide=null,onFinish=null};
::Hooks.ModHook(q);
if(!::SettingRegistered || ::ARTTP.getPercent()!=15 || !::KeyRegistered || !("ARTTP_Pending" in q.m) || typeof q.onUpdate!="function" || typeof q.onHide!="function" || typeof q.onFinish!="function")throw "hook initialization";
print("PASS: registration, dependency queue, MSU slider (1–100, default 15), keybind, world-state hooks\n");
