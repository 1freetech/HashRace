"""Static contract for the battle-style negotiation screen (v0.191)."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1] / "Godot"
scene = (ROOT / "scenes/NegotiationScene.tscn").read_text()
script = (ROOT / "scripts/negotiation_scene.gd").read_text()
stage = (ROOT / "scripts/negotiation_stage.gd").read_text()
manager = (ROOT / "systems/negotiation_manager.gd").read_text()
world = (ROOT / "scripts/world_v165.gd").read_text()

checks = {
    "stage node": 'name="BattleStage"' in scene,
    "opponent card": 'name="OpponentCard"' in scene and 'name="OpponentMeter"' in scene,
    "player card": 'name="PlayerCard"' in scene and 'name="PlayerMeter"' in scene,
    "three commands": all(f'name="{n}"' in scene for n in ("MakeOfferButton", "CounterOfferButton", "WalkAwayButton")) and "SizeUpButton" not in scene,
    "typed amount": 'name="AmountInput" type="LineEdit"' in scene and "func _typed_amount() -> float:" in script,
    "negotiate talk round": "func _negotiate() -> void:" in script and 'make_offer_button.pressed.connect(Callable(self, "_negotiate"))' in script,
    "patience": "func _after_round() -> void:" in script and "patience_max = 10" in script and '"they_walked"' in script,
    "encounter openers": "UNSOLICITED_OPENERS" in script and "func _is_unsolicited() -> bool:" in script,
    "street hails": "func _v192_update_hails(delta: float) -> void:" in world and "_v192_draw_hail(entity, foot)" in world,
    "stage draws both characters": "player_texture" in stage and "opponent_texture" in stage and "CharacterVariants.build_compact_image" in stage,
    "looks applied": "stage.set_looks(_player_look(), _opponent_look())" in script,
    "manager hook": 'negotiation_character_looks' in manager,
    "battle sprites stand still": "CharacterVariants.compact_region(facing, STANDING_POSE)" in stage and "const STANDING_POSE := 0" in stage,
    "dialog portraits": "func _v191_set_portrait(person: int) -> void:" in world,
    "grouped amounts": "func _v191_group_money_labels(node: Node) -> void:" in world,
    "position-aware talks": "position_score" in script and "func _you_need_it_more() -> bool:" in script and "DISTRESSED_OPENERS" in script,
    "fire sale": "func _v193_rival_sale_price(rival: Dictionary) -> float:" in world and "fire_sale_price" in script,
    "living market": "func _v193_ai_deal(rival: Dictionary) -> void:" in world and "func _v193_market_month() -> void:" in world,
    "hashwire reel": "func _v193_update_ticker(delta: float) -> void:" in world and "HASHWIRE" in world,
    "roman reps": '"Cornelia Cachius"' in (ROOT / "scripts/world_towns.gd").read_text() and '"Marcella Mainframia"' in (ROOT / "scripts/world_v086.gd").read_text(),
    "rep memory": "func _v194_memory_context(key: String) -> Dictionary:" in world and "func _v194_note_ignored(key: String) -> void:" in world and "memory_line" in script,
    "gear upgrades": "func v194_upgrade_gear(slot: String) -> bool:" in world and "gear_leverage" in script,
    "live news toggle": "bitcoinversus.tech/wp-json/wp/v2/posts" in world and "func v194_toggle_news() -> String:" in world,
    "custody partner": '"Coldstack Custody"' in (ROOT / "scripts/world_overworld.gd").read_text(),
    "rival ties": "func _v195_shift_tie(a: int, b: int, delta: int, reason: String = \"\") -> void:" in world and "func _v195_rival_month(" in world,
    "rival offers": "func v195_answer_offer(offer_id: int, accept: bool) -> String:" in world and "func _v195_expire() -> void:" in world,
    "rep favours": "func v195_answer_request(req_id: int, accept: bool) -> String:" in world and "broke_word" in world,
    "save load": "func v196_save(slot: String) -> bool:" in world and "func v196_load(slot: String) -> bool:" in world and "ContinueButton" in (ROOT / "scripts/campaign_setup.gd").read_text(),
    "standings and journal": "func _v196_league_text() -> String:" in world and "func _v196_journal_text() -> String:" in world,
    "deal sheet": "func _build_deal_sheet() -> void:" in script and "func change_quantity(steps: int) -> void:" in script and "func _v197_terms(context: Dictionary) -> Dictionary:" in world,
    "selling": "func _submit_sell(amount: float, outcome: String) -> void:" in script and "func _v197_apply_sale(result: Dictionary) -> void:" in world and '"sell_asics"' in world,
    "trade menus": "func _v197_trade_menu(rival_idx: int, entity: Dictionary, direction: String) -> void:" in world,
    "world looks": "func negotiation_character_looks(context: Dictionary) -> Dictionary:" in world,
}
failed = [k for k, ok in checks.items() if not ok]
if failed:
    print("NEGOTIATION BATTLE CONTRACT FAIL:", ", ".join(failed))
    sys.exit(1)
print("NEGOTIATION BATTLE CONTRACT PASS")
