package mods.enter_bomb_fix;

import actor.stateMachine.ActorReviveState;
import brain.stateMachine.State;
import facade.DBFacade;
import mods.api.Context;
import mods.api.Mod;
import openfl.events.Event;

/**
 * When your hero dies, the game's revive panel opens with its "revive me" button selected, so Enter
 * (or a controller's select button), pressed to chat, spends a health bomb. This mod selects the chat
 * button instead as soon as that menu opens: Enter opens the chat, and a bomb is used only when its
 * button is clicked or chosen on purpose.
 *
 * The panel opens a moment after death, once its art is in, so the menu is looked for once a frame,
 * and only while a hero is down; a string compare, then nothing. Nothing is pressed, nothing is sent.
 */
class Main extends Mod {
	static inline final REVIVE_MENU = "REVIVE_MENU";

	var ctx:Context;

	var facade:Null<DBFacade>;

	/** Revive states running, any hero's: the watch runs only while there is one. */
	var down:Int = 0;

	var watching:Bool = false;

	/** The revive menu on top has had its selection moved; again if it comes back on top. */
	var moved:Bool = false;

	override public function init(ctx:Context):Void {
		this.ctx = ctx;
		// This event also fires for every monster's AI state: one class check, nothing else.
		ctx.core.onStateEnter(function(_, state:State) {
			if (Std.isOfType(state, ActorReviveState)) {
				down++;
				watch(true);
			}
		});
		ctx.core.onStateExit(function(_, state:State) {
			if (Std.isOfType(state, ActorReviveState)) {
				down = down > 0 ? down - 1 : 0;
				if (down == 0)
					watch(false);
			}
		});
		ctx.onTownEnter(function() {
			down = 0;
			watch(false);
		});
	}

	override public function ready(ctx:Context):Void {
		facade = ctx.core.facade;
	}

	override public function dispose():Void {
		watch(false);
	}

	function watch(on:Bool):Void {
		if (facade == null || on == watching)
			return;
		watching = on;
		moved = false;
		if (on)
			facade.stageRef.addEventListener(Event.ENTER_FRAME, check);
		else
			facade.stageRef.removeEventListener(Event.ENTER_FRAME, check);
	}

	function check(_):Void {
		var menus = facade.menuNavigationController;
		if (menus == null || menus.getTopUILayer() != REVIVE_MENU) {
			moved = false;
			return;
		}
		if (moved)
			return;
		moved = true;
		var chat = facade.hud == null ? null : facade.hud.chatLog;
		var send = chat == null ? null : chat.chatSendButton;
		var focused = menus.focusedUiObject;
		if (send == null || focused == send || focused == chat.chatLogButton)
			return;
		// The chat's send button opens the chat while nothing is typed.
		menus.setFocusedUiObject(send);
		ctx.log("revive menu: Enter starts on the chat, not the bomb");
	}
}
