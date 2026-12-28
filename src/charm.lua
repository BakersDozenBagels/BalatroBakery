-- KEEP_LITE
local function all_suits(n, hand)
	local suits = SMODS.Suit.obj_buffer
	local counts = {}
	local vals = {}
	for j = 1, #suits do
		vals[j] = {}
		counts[j] = 0
		for i = 1, #hand do
			if hand[i]:is_suit(suits[j], nil, true) then
				counts[j] = counts[j] + 1
				vals[j][#vals[j] + 1] = hand[i]
			end
		end
	end
	local ret = {}
	for k, v in pairs(counts) do
		if v >= n then
			ret[#ret + 1] = vals[k]
		end
	end
	return ret
end

Bakery_API.guard(function()
	SMODS.ObjectType {
		key = 'BakeryCharm',
	}

	Bakery_API.Charm = SMODS.Center:extend {
		required_params = { 'key' },
		unlocked = true,
		discovered = false,
		pos = {
			x = 0,
			y = 0,
		},
		cost = 8,
		config = {},
		consumeable = true,
		set = 'BakeryCharm',
		class_prefix = 'BakeryCharm',
		pools = { 'BakeryCharm' },
		set_card_type_badge = function(self, card, badges)
			badges[#badges + 1] = create_badge(localize 'k_Bakery_charm', G.C.DARK_EDITION, G.C.WHITE, 1.2)
		end,
		load = function(self, card, cardTable, other_card)
			card.T.h = G.CARD_W
			card.T.w = G.CARD_W
		end,
		register = function(self)
			local raw_obj_loc_vars = self.loc_vars
			self.loc_vars = function(self, info_queue, card)
				info_queue[#info_queue + 1] = {
					set = 'Other',
					key = 'Bakery_charm',
				}
				if raw_obj_loc_vars then
					return raw_obj_loc_vars(self, info_queue, card)
				end
			end
			Bakery_API.Charm.super.register(self)
		end,
		equip = function(self, card) end,
		unequip = function(self, card) end,
	}

	SMODS.Atlas {
		key = 'CharmsUtil',
		px = 68,
		py = 68,
		path = 'BakeryCharmsUtil.png',
	}

	SMODS.UndiscoveredSprite {
		key = 'BakeryCharm',
		atlas = 'CharmsUtil',
		pos = {
			x = 0,
			y = 1,
		},
		overlay_pos = {
			x = 0,
			y = 2,
		},
	}

	-- Collection code adapted from Card Sleeves https://github.com/larswijn/CardSleeves/blob/main/CardSleeves.lua
	local function get_charm_tally_of(mod_id)
		local tally, of = 0, 0
		for _, charm in pairs(G.P_CENTER_POOLS.BakeryCharm) do
			if charm.mod.id == mod_id or mod_id == nil then
				of = of + 1
				if charm.discovered then
					tally = tally + 1
				end
			end
		end
		return { tally = tally, of = of }
	end

	local function create_charm_button(tally)
		return UIBox_button {
			count = { tally = tally.tally, of = tally.of },
			minw = 5,
			button = 'your_collection_Bakery_Charms',
			label = { localize 'k_Bakery_charms' },
			id = 'your_collection_Bakery_Charms',
		}
	end

	local raw_smods_create_UIBox_Other_GameObjects = create_UIBox_Other_GameObjects
	function create_UIBox_Other_GameObjects(...)
		local mod_has_charms = false
		local raw_mod_custom_collection_tabs
		if G.ACTIVE_MOD_UI then
			local mod_id = G.ACTIVE_MOD_UI.id
			local tally = get_charm_tally_of(mod_id)
			mod_has_charms = tally.of > 0
			if mod_has_charms then
				raw_mod_custom_collection_tabs = G.ACTIVE_MOD_UI.custom_collection_tabs
				G.ACTIVE_MOD_UI.custom_collection_tabs = function(...)
					local res = raw_mod_custom_collection_tabs and raw_mod_custom_collection_tabs() or {}
					if mod_id == 'Bakery' then
						res[1] = create_charm_button(tally)
					else
						res[#res + 1] = create_charm_button(tally)
					end
					return res
				end
			end
		end

		local res = raw_smods_create_UIBox_Other_GameObjects(...)

		if mod_has_charms then
			G.ACTIVE_MOD_UI.custom_collection_tabs = raw_mod_custom_collection_tabs
		end

		return res
	end

	SMODS.current_mod.custom_collection_tabs = function()
		return { create_charm_button(get_charm_tally_of()) }
	end

	function G.FUNCS.your_collection_Bakery_Charms()
		G.SETTINGS.paused = true
		G.FUNCS.overlay_menu {
			definition = SMODS.card_collection_UIBox(G.P_CENTER_POOLS.BakeryCharm, { 5, 5 }, {
				snap_back = true,
				infotip = localize 'k_BakeryCharmInfo',
				hide_single_page = true,
				collapse_single_page = true,
				h_mod = 0.65,
				modify_card = function(card)
					card.T.h = card.T.w
				end,
			}),
		}
	end

	G.BakeryCharm_locked = {
		unlocked = false,
		max = 1,
		name = 'Locked',
		pos = {
			x = 0,
			y = 0,
		},
		set = 'BakeryCharm',
		atlas = 'Bakery_CharmsUtil',
		cost_mult = 1.0,
		config = {},
	}

	local raw_Card_set_sprites = Card.set_sprites
	function Card:set_sprites(center, front, ...)
		raw_Card_set_sprites(self, center, front, ...)
		if center and center.set == 'BakeryCharm' and not center.unlocked then
			self.children.center.atlas = G.ASSET_ATLAS.Bakery_CharmsUtil
			self.children.center.scale = {
				x = G.ASSET_ATLAS.Bakery_CharmsUtil.px,
				y = G.ASSET_ATLAS.Bakery_CharmsUtil.py,
			}
			self.children.center.scale_mag = math.min(
				G.ASSET_ATLAS.Bakery_CharmsUtil.px / (self.children.center.VT.W or 1),
				G.ASSET_ATLAS.Bakery_CharmsUtil.py / (self.children.center.VT.H or 1)
			)
			self.children.center:set_sprite_pos {
				x = 0,
				y = 0,
			}
		end
	end

	sendInfoMessage('Card:set_sprites() patched. Reason: Charm Unlocking', 'Bakery')

	function Bakery_API.get_charm_count()
		return (G.GAME.starting_params.Bakery_charms_in_shop or 1) + (G.GAME.modifiers.Bakery_extra_charms or 0)
	end

	function Bakery_API.get_next_charms(ret, count)
		ret = ret or {
			spawn = {},
		}
		local _pool, _pool_key = get_current_pool 'BakeryCharm'
		local already = 0
		G.GAME.current_round.Bakery_charm = G.GAME.current_round.Bakery_charm or {
			spawn = {},
		}
		for _, v in ipairs(_pool) do
			if G.GAME.current_round.Bakery_charm.spawn[v] then
				already = already + 1
			end
		end
		for _ = 1, math.min(SMODS.size_of_pool(_pool) - already, count or Bakery_API.get_charm_count()) do
			local center = pseudorandom_element(_pool, pseudoseed(_pool_key))
			local it = 1
			while center == 'UNAVAILABLE' or G.GAME.current_round.Bakery_charm.spawn[center] do
				it = it + 1
				center = pseudorandom_element(_pool, pseudoseed(_pool_key .. '_resample' .. it))
			end

			ret[#ret + 1] = center
			ret.spawn[center] = true
		end
		return ret
	end

	function Bakery_API.add_charms_to_shop()
		local charms_to_spawn = 0
		G.GAME.current_round.Bakery_charm = G.GAME.current_round.Bakery_charm or {
			spawn = {},
		}
		for _ in pairs(G.GAME.current_round.Bakery_charm.spawn) do
			charms_to_spawn = charms_to_spawn + 1
		end
		if charms_to_spawn < Bakery_API.get_charm_count() then
			Bakery_API.get_next_charms(G.GAME.current_round.Bakery_charm)
		end
		for _, key in ipairs(G.GAME.current_round.Bakery_charm or {}) do
			if G.P_CENTERS[key] and G.GAME.current_round.Bakery_charm.spawn[key] and key ~= 'j_joker' then
				Bakery_API.add_charm_to_shop(key, 'shop_voucher')
			end
		end
	end

	function Bakery_API.add_charm_to_shop(key, source)
		assert(key, 'Expected a key')
		assert(G.P_CENTERS[key], 'Invalid charm key: ' .. key)
		local card = Card(
			G.shop_vouchers.T.x + G.shop_vouchers.T.w / 2,
			G.shop_vouchers.T.y,
			G.CARD_W,
			G.CARD_W,
			G.P_CARDS.empty,
			G.P_CENTERS[key],
			{
				bypass_discovery_center = true,
				bypass_discovery_ui = true,
			}
		)
		card[source] = true
		create_shop_card_ui(card, 'Charm', G.shop_vouchers)
		card:start_materialize()
		G.shop_vouchers:emplace(card)
		G.shop_vouchers.config.card_limit = #G.shop_vouchers.cards
		return card
	end

	function Bakery_API.equip_button(card)
		return {
			n = G.UIT.ROOT,
			config = {
				ref_table = card,
				minw = 1.1,
				maxw = 1.3,
				padding = 0.1,
				align = 'bm',
				colour = G.C.GREEN,
				shadow = true,
				r = 0.08,
				minh = 0.94,
				func = 'Bakery_can_equip',
				one_press = true,
				button = 'Bakery_equip_from_shop',
				hover = true,
			},
			nodes = {
				{
					n = G.UIT.T,
					config = {
						text = localize 'b_Bakery_equip',
						colour = G.C.WHITE,
						scale = 0.4,
					},
				},
			},
		}
	end

	local to_big = to_big or function(...)
		return ...
	end
	G.FUNCS.Bakery_can_equip = function(e)
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_DuctTape'
			or to_big(e.config.ref_table.cost) > to_big(G.GAME.dollars) - to_big(G.GAME.bankrupt_at)
		then
			e.config.colour = G.C.UI.BACKGROUND_INACTIVE
			e.config.button = nil
		else
			e.config.colour = G.C.GREEN
			e.config.button = 'Bakery_equip_from_shop'
		end
	end
	G.FUNCS.Bakery_equip_from_shop = function(e)
		e.config.button = nil
		local card = e.config.ref_table
		local area = card.area
		local prev_state = G.STATE

		G.TAROT_INTERRUPT = G.STATE
		G.STATE = (G.STATE == G.STATES.TAROT_PACK and G.STATES.TAROT_PACK)
			or (G.STATE == G.STATES.PLANET_PACK and G.STATES.PLANET_PACK)
			or (G.STATE == G.STATES.SPECTRAL_PACK and G.STATES.SPECTRAL_PACK)
			or (G.STATE == G.STATES.STANDARD_PACK and G.STATES.STANDARD_PACK)
			or (G.STATE == G.STATES.BUFFOON_PACK and G.STATES.BUFFOON_PACK)
			or G.STATES.PLAY_TAROT

		G.CONTROLLER.locks.use = true

		if card.children.use_button then
			card.children.use_button:remove()
			card.children.use_button = nil
		end
		if card.children.price then
			card.children.price:remove()
			card.children.price = nil
		end

		if card.area then
			card.area:remove_card(card)
		end

		delay(0.1)
		G.GAME.round_scores.cards_purchased.amt = G.GAME.round_scores.cards_purchased.amt + 1
		e.config.ref_table:Bakery_equip()

		G.E_MANAGER:add_event(Event {
			trigger = 'after',
			delay = 0.1,
			func = function()
				G.STATE = prev_state
				G.TAROT_INTERRUPT = nil
				G.CONTROLLER.locks.use = false

				if area and area.cards[1] then
					G.E_MANAGER:add_event(Event {
						func = function()
							G.CONTROLLER.interrupt.focus = nil
							G.CONTROLLER:snap_to {
								node = G.shop:get_UIE_by_ID 'next_round_button',
							}
							return true
						end,
					})
				end
				return true
			end,
		})
	end

	local raw_G_FUNCS_redeem_from_shop = G.FUNCS.redeem_from_shop
	function G.FUNCS.redeem_from_shop(e, ...)
		if e.config.ref_table.config.center.set == 'BakeryCharm' then
			return G.FUNCS.Bakery_equip_from_shop(e)
		end
		return raw_G_FUNCS_redeem_from_shop(e, ...)
	end

	local raw_G_FUNCS_can_redeem = G.FUNCS.can_redeem
	function G.FUNCS.can_redeem(e, ...)
		if e.config.ref_table.config.center.set == 'BakeryCharm' then
			return G.FUNCS.Bakery_can_equip(e)
		end
		return raw_G_FUNCS_can_redeem(e, ...)
	end

	local raw_CardArea_emplace = CardArea.emplace
	function CardArea:emplace(card, ...)
		if self == G.consumeables and card.ability.set == 'BakeryCharm' then
			card:remove_from_area()
			card:Bakery_equip(true)
			return
		end

		return raw_CardArea_emplace(self, card, ...)
	end

	function Card:Bakery_equip(not_bought)
		if self.config.center.set ~= 'BakeryCharm' then
			return
		end
		stop_use()
		if not self.config.center.discovered then
			discover_card(self.config.center)
		end
		if self.shop_voucher then
			G.GAME.current_round.Bakery_charm.spawn[self.config.center_key] = false
		end

		if G.GAME.Bakery_charm then
			G.P_CENTERS[G.GAME.Bakery_charm]:unequip(G.Bakery_charm_area.cards[1])
			G.GAME.used_jokers[G.GAME.Bakery_charm] = nil
			if not G.Bakery_charm_area.cards[1] then
				sendWarnMessage('No charm was found in G.Bakery_charm_area to destroy.', 'Bakery')
			else
				G.Bakery_charm_area.cards[1]:start_dissolve()
			end
		end
		G.GAME.Bakery_charm = self.config.center_key
		G.GAME.used_jokers[self.config.center_key] = true
		G.Bakery_charm_area:emplace(self)
		if self.cost ~= 0 and not not_bought then
			ease_dollars(-self.cost)
			inc_career_stat('c_shop_dollars_spent', self.cost)
		end
		-- TODO: stat tracking
		-- inc_career_stat('c_vouchers_bought', 1)
		-- set_voucher_usage(self)

		self.config.center:equip(self)
		delay(0.6)
		if not not_bought then
			SMODS.calculate_context {
				buying_card = true,
				card = self,
			}
		end

		if G.GAME.modifiers.inflation and not not_bought then
			G.GAME.inflation = G.GAME.inflation + 1
			G.E_MANAGER:add_event(Event {
				func = function()
					for _, v in pairs(G.I.CARD) do
						if v.set_cost then
							v:set_cost()
						end
					end
					return true
				end,
			})
		end
	end

	function SMODS.current_mod.custom_card_areas(game)
		game.Bakery_charm_area = CardArea(
			game.deck.T.x + game.deck.T.w / 2 - 0.8 * G.CARD_W / 2,
			game.deck.T.y - 0.9 * game.deck.T.h,
			0.95 * G.CARD_W,
			0.95 * G.CARD_W,
			{
				card_limit = 1,
				type = 'joker',
				highlight_limit = 1,
			}
		)
		game.Bakery_charm_area.ARGS.invisible_area_types = {
			joker = 1,
		}
	end

	local raw_set_screen_positions = set_screen_positions
	function set_screen_positions(...)
		raw_set_screen_positions(...)
		if G.STAGE == G.STAGES.RUN and G.Bakery_charm_area then
			G.Bakery_charm_area.T.x = G.TILE_W - G.Bakery_charm_area.T.w - 0.5
			G.Bakery_charm_area.T.y = G.TILE_H - G.deck.T.h - 1.2 * G.Bakery_charm_area.T.h
		end
	end

	local raw_CardArea_can_highlight = CardArea.can_highlight
	function CardArea:can_highlight(card, ...)
		return self ~= G.Bakery_charm_area and raw_CardArea_can_highlight(self, card, ...)
	end

	sendInfoMessage('set_screen_positions() and CardArea:can_highlight() patched. Reason: Charm rendering', 'Bakery')

	SMODS.PokerHandPart {
		key = 's_2',
		func = function(hand)
			return all_suits(2, hand)
		end,
	}
	SMODS.PokerHandPart {
		key = 's_3',
		func = function(hand)
			return all_suits(3, hand)
		end,
	}
	SMODS.PokerHandPart {
		key = 's_all_pairs',
		func = function(hand)
			local _2 = all_suits(2, hand)
			if not next(_2) then
				return {}
			end
			return { SMODS.merge_lists(_2) }
		end,
	}
end)
-- END_KEEP_LITE

SMODS.Atlas {
	key = 'Charms',
	px = 68,
	py = 68,
	path = 'BakeryCharms.png',
}

local raw_get_flush = get_flush
function get_flush(hand, ...)
	if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Palette' then
		local suits = SMODS.Suit.obj_buffer
		local suit = {}
		local count = 0
		for j = 1, #suits do
			for i = 1, #hand do
				if not suit[j] and hand[i]:is_suit(suits[j], nil, true) then
					suit[j] = true
					count = count + 1
				end
			end
		end
		if count >= 4 then
			return { hand }
		end
	end
	return raw_get_flush(hand, ...)
end

Bakery_API.Charm {
	key = 'Palette',
	pos = {
		x = 0,
		y = 0,
	},
	atlas = 'Charms',
	unlocked = false,
	locked_loc_vars = function()
		return {
			vars = { 52 },
		}
	end,
	check_for_unlock = function(_, args)
		if args.type ~= 'modify_deck' or not G.playing_cards then
			return
		end
		local suits = SMODS.Suit.obj_buffer
		for _, s in pairs(suits) do
			local count = 0
			for _, v in pairs(G.playing_cards) do
				if v:is_suit(s, true) then
					count = count + 1
					if count >= 52 then
						return true
					end
				end
			end
		end
	end,
}

Bakery_API.no_update_joker_display = false

local raw_evaluate_poker_hand = evaluate_poker_hand
function evaluate_poker_hand(hand, ...)
	if G.GAME.Bakery_charm ~= 'BakeryCharm_Bakery_AnaglyphLens' or #hand == 0 then
		return raw_evaluate_poker_hand(hand, ...)
	end
	local dup = hand[1]
	local x = hand[1].T.x
	for i = 2, #hand do
		if hand[i].T.x < x then
			x = hand[i].T.x
			dup = hand[i]
		end
	end
	local clone = Card(0, 0, 0, 0, dup.config.card, dup.config.center, {
		playing_card = dup.playing_card,
	})
	table.insert(hand, 1, clone)
	local ret = raw_evaluate_poker_hand(hand, ...)
	assert(table.remove(hand, 1) == clone)
	local ret2 = {}
	for k, v in pairs(ret) do
		ret2[k] = {}
		for k2, v2 in pairs(v) do
			ret2[k][k2] = {}
			local min = 0
			for k3, v3 in pairs(v2) do
				if v3 ~= clone then
					ret2[k][k2][k3 - min] = v3
				else
					min = min + 1
				end
			end
		end
	end
	Bakery_API.no_update_joker_display = true
	clone:remove()
	Bakery_API.no_update_joker_display = false
	return ret2
end

local raw_five_of_a_kind_modify_display_text = SMODS.PokerHands['Five of a Kind'].modify_display_text
SMODS.PokerHand:take_ownership('Five of a Kind', {
	modify_display_text = function(_, scoring_hand, ...)
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_AnaglyphLens' and next(get_X_same(5, scoring_hand, true)) then
			return 'Bakery_SixOfAKind'
		end
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree'
			and #all_suits(3, scoring_hand) >= 1
			and #all_suits(2, scoring_hand) >= 2
		then
			return 'Bakery_FullFive'
		end
		if raw_five_of_a_kind_modify_display_text then
			return raw_five_of_a_kind_modify_display_text(_, scoring_hand, ...)
		end
	end,
}, true)

local raw_flush_five_modify_display_text = SMODS.PokerHands['Flush Five'].modify_display_text
SMODS.PokerHand:take_ownership('Flush Five', {
	modify_display_text = function(_, scoring_hand, ...)
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_AnaglyphLens' and next(get_X_same(5, scoring_hand, true)) then
			return 'Bakery_FlushSix'
		end
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree'
			and #all_suits(3, scoring_hand) >= 1
			and #all_suits(2, scoring_hand) >= 2
		then
			return 'Bakery_FullFlushFive'
		end
		if raw_flush_five_modify_display_text then
			return raw_flush_five_modify_display_text(_, scoring_hand, ...)
		end
	end,
}, true)

local raw_two_pair_modify_display_text = SMODS.PokerHands['Two Pair'].modify_display_text
SMODS.PokerHand:take_ownership('Two Pair', {
	modify_display_text = function(_, scoring_hand, ...)
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_AnaglyphLens'
			and #scoring_hand == 5
			and #get_X_same(2, scoring_hand, true) >= 2
			and not SMODS.has_no_rank(scoring_hand[1])
		then
			return 'Bakery_ThreePair'
		end
		if raw_two_pair_modify_display_text then
			return raw_two_pair_modify_display_text(_, scoring_hand, ...)
		end
	end,
}, true)

local function default_straight(hand)
	return get_straight(hand, SMODS.four_fingers(), SMODS.shortcut(), SMODS.wrap_around_straight())
end

local raw_Flush_House_evaluate = SMODS.PokerHands['Flush House'].evaluate
local raw_flush_house_modify_display_text = SMODS.PokerHands['Flush House'].modify_display_text
SMODS.PokerHand:take_ownership('Flush House', {
	evaluate = function(parts, ...)
		local val = raw_Flush_House_evaluate(parts, ...)
		return Bakery_API.maximus_full_house_compat(parts, val, true)
	end,
	modify_display_text = function(_, scoring_hand, ...)
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_AnaglyphLens' and #scoring_hand == 5 then
			local dup = scoring_hand[1]
			local x = scoring_hand[1].T.x
			for i = 2, #scoring_hand do
				if scoring_hand[i].T.x < x then
					x = scoring_hand[i].T.x
					dup = scoring_hand[i]
				end
			end
			if next(get_X_same(4, scoring_hand, true)) then
				return 'Bakery_FlushMansion'
			end
			local _3 = SMODS.merge_lists(get_X_same(3, scoring_hand, true))
			for _, v in ipairs(_3) do
				if v == dup then
					return 'Bakery_FlushMansion'
				end
			end
			if next(_3) then
				local _2 = SMODS.merge_lists(get_X_same(2, scoring_hand, true))
				for _, v in ipairs(_2) do
					if v == dup then
						return 'Bakery_FlushTriplets'
					end
				end
			end
		end
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree' and next(default_straight(scoring_hand)) then
			local royal = true
			for j = 1, #scoring_hand do
				local rank = SMODS.Ranks[scoring_hand[j].base.value]
				royal = royal and (rank.key == 'Ace' or rank.key == '10' or rank.face)
			end
			return royal and 'Bakery_RoyalFlushHouse' or 'Bakery_StraightFlushHouse'
		end
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree'
			and #all_suits(3, scoring_hand) >= 1
			and #all_suits(2, scoring_hand) >= 2
			and #get_X_same(3, scoring_hand, true) >= 1
			and #get_X_same(2, scoring_hand, true) >= 2
		then
			return 'Bakery_StuffedFlush'
		end
		if raw_flush_house_modify_display_text then
			return raw_flush_house_modify_display_text(_, scoring_hand, ...)
		end
	end,
}, true)

local raw_flush_modify_display_text = SMODS.PokerHands['Flush'].modify_display_text
SMODS.PokerHand:take_ownership('Flush', {
	modify_display_text = function(_, scoring_hand, ...)
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_AnaglyphLens'
			and #scoring_hand == 5
			and #get_X_same(2, scoring_hand, true) >= 2
			and not SMODS.has_no_rank(scoring_hand[1])
			and next(all_suits(5, scoring_hand))
		then
			return 'Bakery_FlushThreePair'
		end
		if raw_flush_modify_display_text then
			return raw_flush_modify_display_text(_, scoring_hand, ...)
		end
	end,
}, true)

Bakery_API.credit(Bakery_API.Charm {
	key = 'AnaglyphLens',
	pos = {
		x = 1,
		y = 0,
	},
	atlas = 'Charms',
	artist = 'SadCube',
	unlocked = false,
	locked_loc_vars = function()
		return {
			vars = { 9, G.P_TAGS.tag_double.discovered and localize 'b_Bakery_double_tags' or localize 'k_unknown' },
		}
	end,
	check_for_unlock = function()
		local count = 0
		for _, v in ipairs(G.GAME.tags) do
			if v.key == 'tag_double' then
				count = count + 1
			end
		end
		return count >= 9
	end,
	update = function()
		if G.STATE == G.STATES.SELECTING_HAND and G.hand then
			G.hand:parse_highlighted()
		end
	end,
})

-- KEEP_LITE
Bakery_API.guard(function()
	function Bakery_API.maximus_full_house_compat(_, val)
		return val
	end
end)
-- END_KEEP_LITE
function Bakery_API.maximus_full_house_compat(parts, val, flush)
	if
		G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree'
		and #parts.Bakery_s_3 >= 1
		and #parts.Bakery_s_2 >= 2
		and #parts.Bakery_s_all_pairs[1] >= 5
		and (not flush or next(parts._flush))
	then
		val = { SMODS.merge_lists(val, parts.Bakery_s_all_pairs) }
	end
	return val
end

local raw_Full_House_evaluate = SMODS.PokerHands['Full House'].evaluate
local raw_Full_House_modify_display_text = SMODS.PokerHands['Full House'].modify_display_text
SMODS.PokerHand:take_ownership('Full House', {
	evaluate = function(parts)
		local val = raw_Full_House_evaluate(parts)
		return Bakery_API.maximus_full_house_compat(parts, val)
	end,
	modify_display_text = function(_, scoring_hand)
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree'
			and #all_suits(3, scoring_hand) >= 1
			and #all_suits(2, scoring_hand) >= 2
			and #get_X_same(3, scoring_hand, true) >= 1
			and #get_X_same(2, scoring_hand, true) >= 2
		then
			return 'Bakery_StuffedHouse'
		end
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Pedigree' and next(default_straight(scoring_hand)) then
			return 'Bakery_StraightHouse'
		end
		if
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_AnaglyphLens'
			and #get_X_same(3, scoring_hand, true) >= 1
			and #get_X_same(2, scoring_hand, true) >= 2
		then
			return 'Bakery_TwoTriplets'
		end
		if raw_Full_House_modify_display_text then
			return raw_Full_House_modify_display_text()
		end
	end,
}, true)

Bakery_API.Charm {
	key = 'Pedigree',
	pos = {
		x = 2,
		y = 0,
	},
	atlas = 'Charms',
}

local function can_discard_zero()
	return G.GAME.current_round.discards_left > 0
		and #G.hand.highlighted <= 0
		and (
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Obsession'
			or (
				G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Rune'
				and #G.consumeables.cards + G.GAME.consumeable_buffer < G.consumeables.config.card_limit
			)
		)
end

local raw_G_FUNCS_can_discard = G.FUNCS.can_discard
function G.FUNCS.can_discard(e, ...)
	if can_discard_zero() then
		e.config.colour = G.C.RED
		e.config.button = 'Bakery_discard_zero'
	else
		return raw_G_FUNCS_can_discard(e, ...)
	end
end

sendInfoMessage('G.FUNCS.can_discard() patched. Reason: Discarding zero cards', 'Bakery')

G.FUNCS.Bakery_discard_zero = function()
	if not can_discard_zero() then
		return
	end

	stop_use()
	G.CONTROLLER.interrupt.focus = true
	G.CONTROLLER:save_cardarea_focus 'hand'

	for _, v in ipairs(G.playing_cards) do
		v.ability.forced_selection = nil
	end

	if G.CONTROLLER.focused.target and G.CONTROLLER.focused.target.area == G.hand then
		G.card_area_focus_reset = {
			area = G.hand,
			rank = G.CONTROLLER.focused.target.rank,
		}
	end

	SMODS.calculate_context {
		pre_discard = true,
		full_hand = G.hand.highlighted,
	}

	if G.GAME.Bakery_charm then
		juice_card(G.Bakery_charm_area.cards[1])
	end
	if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Rune' then
		G.GAME.consumeable_buffer = G.GAME.consumeable_buffer + 1
		G.E_MANAGER:add_event(Event {
			func = function()
				SMODS.add_card {
					set = 'Tarot',
					key_append = 'BakeryCharm_Bakery_Rune',
				}
				G.GAME.consumeable_buffer = 0
				return true
			end,
		})
	elseif G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Obsession' then
		ease_dollars(G.Bakery_charm_area.cards[1].ability.extra.money)
	end

	if G.GAME.modifiers.discard_cost then
		ease_dollars(-G.GAME.modifiers.discard_cost)
	end
	ease_discard(-1)
	G.GAME.current_round.discards_used = G.GAME.current_round.discards_used + 1
	G.STATE = G.STATES.DRAW_TO_HAND
	G.E_MANAGER:add_event(Event {
		trigger = 'immediate',
		func = function()
			if G.SCORING_COROUTINE then
				return false
			end
			G.STATE_COMPLETE = false
			return true
		end,
	})
end

Bakery_API.Charm {
	key = 'Epitaph',
	pos = {
		x = 3,
		y = 0,
	},
	atlas = 'Charms',
	unlocked = false,
	config = {
		extra = {
			dollars = 3,
		},
	},
	loc_vars = function(_, info_queue, card)
		info_queue[#info_queue + 1] = G.P_CENTERS.m_stone
		return {
			vars = { card.ability.extra.dollars },
		}
	end,
	calculate = function(_, card, context)
		if
			not card.debuff
			and context.individual
			and context.cardarea == G.play
			and context.other_card.config.center.key == 'm_stone'
		then
			juice_card(card)
			return {
				dollars = card.ability.extra.dollars,
				card = context.other_card,
			}
		end
	end,
	check_for_unlock = function(_, args)
		if args.type ~= 'modify_deck' or not G.playing_cards or #G.playing_cards == 0 then
			return
		end
		for _, v in pairs(G.playing_cards) do
			if not SMODS.always_scores(v) then
				return
			end
		end
		return true
	end,
}

Bakery_API.credit(Bakery_API.Charm {
	key = 'Rune',
	pos = {
		x = 4,
		y = 0,
	},
	atlas = 'Charms',
	artist = 'GhostSalt',
	unlocked = false,
	locked_loc_vars = function()
		return {
			vars = { 26 },
		}
	end,
	check_for_unlock = function()
		return G.hand and #G.hand.cards >= 26
	end,
})

local juicing = false
local raw_Game_update_draw_to_hand = Game.update_draw_to_hand
function Game:update_draw_to_hand(dt, ...)
	local function condition()
		juicing = (
			G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Obsession'
			or G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Rune'
		)
			and G.GAME.current_round
			and G.GAME.current_round.discards_left > 0
			and G.STATE ~= G.STATES.ROUND_EVAL
		return juicing
	end
	if not juicing and condition() then
		juice_card_until(G.Bakery_charm_area.cards[1], condition, true)
	end
	return raw_Game_update_draw_to_hand(self, dt, ...)
end

sendInfoMessage('Game:update_draw_to_hand() patched. Reason: Discard zero Charms juice', 'Bakery')

Bakery_API.Charm {
	key = 'Obsession',
	pos = {
		x = 0,
		y = 1,
	},
	atlas = 'Charms',
	unlocked = false,
	config = {
		extra = {
			money = 3,
		},
	},
	loc_vars = function(_, _, card)
		return {
			vars = { card.ability.extra.money },
		}
	end,
	check_for_unlock = function(_, args)
		return args.type == 'win' and G.GAME.round_scores.cards_discarded.amt == 0
	end,
}

Bakery_API.credit(Bakery_API.Charm {
	key = 'Introversion',
	pos = {
		x = 1,
		y = 1,
	},
	atlas = 'Charms',
	artist = 'GhostSalt',
	config = {
		extra = {},
	},
	equip = function(_, card)
		card.ability.extra.prior = G.GAME.joker_rate
		G.GAME.joker_rate = 0
	end,
	unequip = function(_, card)
		G.GAME.joker_rate = card.ability.extra.prior
	end,
})

Bakery_API.credit(Bakery_API.Charm {
	key = 'Extroversion',
	pos = {
		x = 2,
		y = 1,
	},
	atlas = 'Charms',
	artist = 'GhostSalt',
	config = {
		extra = {},
	},
	equip = function(_, card)
		card.ability.extra.prior_t = G.GAME.tarot_rate
		card.ability.extra.prior_p = G.GAME.planet_rate
		G.GAME.tarot_rate = 0
		G.GAME.planet_rate = 0
	end,
	unequip = function(_, card)
		G.GAME.tarot_rate = card.ability.extra.prior_t
		G.GAME.planet_rate = card.ability.extra.prior_p
	end,
})

Bakery_API.Charm {
	key = 'Coin',
	pos = {
		x = 3,
		y = 1,
	},
	atlas = 'Charms',
	config = {
		extra = {
			mod = 1,
		},
	},
	loc_vars = function(_, _, card)
		return {
			vars = { card.ability.extra.mod },
		}
	end,
}

local raw_e_negative_get_weight = G.P_CENTERS.e_negative.get_weight
SMODS.Edition:take_ownership('negative', {
	get_weight = function(self, ...)
		local w = raw_e_negative_get_weight(self, ...)
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Void' then
			w = w * G.Bakery_charm_area.cards[1].ability.extra.mod
		end
		return w
	end,
}, true)

Bakery_API.Charm {
	key = 'Void',
	pos = {
		x = 4,
		y = 1,
	},
	atlas = 'Charms',
	unlocked = false,
	config = {
		extra = {
			mod = 10,
		},
	},
	locked_loc_vars = function()
		return {
			vars = { 10 },
		}
	end,
	loc_vars = function(_, _, card)
		return {
			vars = { card.ability.extra.mod },
		}
	end,
	check_for_unlock = function(_, args)
		if args.type ~= 'modify_jokers' or not G.jokers then
			return
		end
		return #G.jokers.cards >= 10
	end,
}

Bakery_API.Charm {
	key = 'PetriDish',
	pos = { x = 0, y = 3 },
	atlas = 'Charms',
	unlocked = false,
	config = {
		extra = 2,
	},
	loc_vars = function(_, _, card)
		return { vars = { card.ability.extra } }
	end,
	locked_loc_vars = function()
		return {
			vars = {
				G.P_CENTERS.j_perkeo.discovered and localize {
					type = 'name_text',
					key = 'j_perkeo',
					set = 'Joker',
				} or localize 'k_unknown',
				G.P_CENTERS.c_Bakery_Scribe.discovered and localize {
					type = 'name_text',
					key = 'c_Bakery_Scribe',
					set = 'Tarot',
				} or localize 'k_unknown',
			},
		}
	end,
	check_for_unlock = function(_, args)
		return args.type == 'Bakery_Scribe_Joker' and args.key == 'j_perkeo'
	end,
	equip = function(_, card)
		G.consumeables.config.card_limit = G.consumeables.config.card_limit + card.ability.extra
	end,
	unequip = function(_, card)
		G.consumeables.config.card_limit = G.consumeables.config.card_limit - card.ability.extra
	end,
}

Bakery_API.Charm {
	key = 'Cogwheel',
	pos = { x = 1, y = 3 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = { antes = 2, cards = 1 } },
	loc_vars = function(_, _, card)
		return { vars = { card.ability.extra.antes, card.ability.extra.cards } }
	end,
	locked_loc_vars = function()
		return { vars = { 16 } }
	end,
	check_for_unlock = function()
		return G.GAME.round_resets.ante > 16
	end,
	equip = function(_, card)
		ease_ante(-card.ability.extra.antes)
		G.GAME.round_resets.blind_ante = G.GAME.round_resets.blind_ante or G.GAME.round_resets.ante
		G.GAME.round_resets.blind_ante = G.GAME.round_resets.blind_ante - card.ability.extra.antes
		change_shop_size(-card.ability.extra.cards)
	end,
	unequip = function(_, card)
		ease_ante(card.ability.extra.antes)
		G.GAME.round_resets.blind_ante = G.GAME.round_resets.blind_ante or G.GAME.round_resets.ante
		G.GAME.round_resets.blind_ante = G.GAME.round_resets.blind_ante + card.ability.extra.antes
		change_shop_size(card.ability.extra.cards)
	end,
}

Bakery_API.Charm {
	key = 'OopsAll20s',
	pos = { x = 2, y = 3 },
	atlas = 'Charms',
	calculate = function(_, _, context)
		if context.mod_probability then
			return { numerator = context.numerator * 2 }
		end
	end,
}

Bakery_API.Charm {
	key = 'Fortuna',
	pos = { x = 3, y = 3 },
	atlas = 'Charms',
	loc_vars = function(_, info_queue)
		info_queue[#info_queue + 1] = G.P_CENTERS.c_wheel_of_fortune
		return {
			vars = {
				localize {
					type = 'name_text',
					key = 'c_wheel_of_fortune',
					set = 'Tarot',
				},
				localize {
					type = 'name_text',
					key = 'e_foil',
					set = 'Edition',
				},
				localize {
					type = 'name_text',
					key = 'e_holo',
					set = 'Edition',
				},
			},
		}
	end,
}

Bakery_API.Charm {
	key = 'MementoMori',
	pos = { x = 4, y = 3 },
	atlas = 'Charms',
	unlocked = false,
	loc_vars = function(_, info_queue)
		info_queue[#info_queue + 1] = G.P_CENTERS.c_death
		return {
			vars = {
				localize {
					type = 'name_text',
					key = 'c_death',
					set = 'Tarot',
				},
			},
		}
	end,
	check_for_unlock = function()
		if not G.playing_cards or #G.playing_cards < 2 then
			return false
		end

		local ignored = { played_this_ante = true, times_played = true, suit_nominal_original = true }
		local function eq(a, b)
			if type(a) ~= type(b) then
				return false
			end
			if type(a) ~= 'table' then
				return a == b
			end
			for k, v in pairs(a) do
				if not ignored[k] and not eq(v, b[k]) then
					return false
				end
			end
			return true
		end

		for _, card in pairs(G.playing_cards) do
			if
				not eq(card.ability, G.playing_cards[1].ability)
				or not eq(card.base, G.playing_cards[1].base)
				or not eq(card.edition, G.playing_cards[1].edition)
				or card.seal ~= G.playing_cards[1].seal
			then
				return false
			end
		end
		return true
	end,
	calculate = function(self, card, context)
		if context.create_booster_card and context.booster.config.center.kind == 'Arcana' then
			return {
				booster_create_flags = {
					key = 'c_death',
				},
			}
		end
	end,
}

Bakery_API.Charm {
	key = 'FullMoon',
	pos = { x = 0, y = 4 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = false },
	check_for_unlock = function()
		if not G.jokers or not G.jokers.cards or #G.jokers.cards < 3 then
			return false
		end

		local found = 0
		for _, card in pairs(G.jokers.cards) do
			if card:has_attribute 'bakery_werewolf' then
				found = found + 1
				if found >= 3 then
					return true
				end
			end
		end
		return false
	end,
	equip = function(_, charm)
		charm.ability.extra = true
		for _, card in pairs(G.jokers.cards) do
			if
				card:has_attribute 'bakery_werewolf'
				and not card.ability.extra.flipped
				and not card.ability.extra.flipping
			then
				Bakery_API.flip_double_sided(card)
			end
		end
		charm.ability.extra = false
	end,
}

local copying_werewolf = false
local raw_copy_card = copy_card
function copy_card(other, ...)
	if
		other
		and other.config
		and other.config.center
		and other:has_attribute 'bakery_werewolf'
		and other.ability
		and other.ability.extra
		and (other.ability.extra.flipped or other.ability.extra.flipping)
	then
		copying_werewolf = true
	end
	local ret = { raw_copy_card(other, ...) }
	copying_werewolf = false
	return unpack(ret)
end

local raw_Card_set_ability = Card.set_ability
function Card:set_ability(center, initial, ...)
	raw_Card_set_ability(self, center, initial, ...)

	if center.set == 'BakeryCharm' then
		self.T.h = self.T.w
	end

	if
		G.GAME.Bakery_charm == 'BakeryCharm_Bakery_FullMoon'
		and (center.attributes or {}).bakery_werewolf
		and (not self.ability.extra or (not self.ability.extra.flipped and not self.ability.extra.flipping))
		and not copying_werewolf
	then
		G.Bakery_charm_area.cards[1].ability.extra = true
		Bakery_API.flip_double_sided(self)
		G.Bakery_charm_area.cards[1].ability.extra = false
	end
end

Bakery_API.Charm {
	key = 'OrdinaryStone',
	pos = { x = 1, y = 4 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = 15 },
	locked_loc_vars = function(self)
		return {
			vars = {
				self.config.extra,
			},
		}
	end,
	check_for_unlock = function(self)
		local count = 0
		for _, c in pairs(G.P_CENTER_POOLS.BakeryCharm) do
			if c.discovered then
				count = count + 1
				if count >= self.config.extra then
					return true
				end
			end
		end
	end,
}

local raw_CardArea_shuffle = CardArea.shuffle
function CardArea:shuffle(...)
	if G.GAME.Bakery_charm ~= 'BakeryCharm_Bakery_OrdinaryStone' or self ~= G.deck then
		return raw_CardArea_shuffle(self, ...)
	end
end

-- KEEP_LITE
function Bakery_API.soul_rate()
	-- END_KEEP_LITE
	if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_CrackedMarble' then
		return 1 - 0.003 * G.Bakery_charm_area.cards[1].ability.extra
	end
	-- KEEP_LITE
	return 1 - 0.003
end

-- END_KEEP_LITE

Bakery_API.Charm {
	key = 'CrackedMarble',
	pos = { x = 2, y = 4 },
	atlas = 'Charms',
	unlocked = true,
	config = { extra = 7.7 },

	loc_vars = function(_, info_queue, card)
		if G.P_CENTERS.c_soul.discovered then
			info_queue[#info_queue + 1] = G.P_CENTERS.c_soul
		end
		return {
			vars = {
				G.P_CENTERS.c_soul.discovered and localize {
					type = 'name_text',
					key = 'c_soul',
					set = 'Spectral',
				} or localize 'k_unknown',
				card.ability.extra,
			},
		}
	end,
}

Bakery_API.Charm {
	key = 'MilkyWay',
	pos = { x = 3, y = 4 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = 2 },
	loc_vars = function(_, _, card)
		return { vars = { card.ability.extra } }
	end,
	locked_loc_vars = function()
		return {
			vars = {
				G.P_CENTERS.c_Bakery_Astrology.discovered and localize {
					type = 'name_text',
					key = 'c_Bakery_Astrology',
					set = 'Spectral',
				} or localize 'k_unknown',
				10,
				G.PROFILES[G.SETTINGS.profile].consumeable_usage.c_Bakery_Astrology
						and G.PROFILES[G.SETTINGS.profile].consumeable_usage.c_Bakery_Astrology.count
					or 0,
			},
		}
	end,
	check_for_unlock = function()
		return (
			G.PROFILES[G.SETTINGS.profile]
				and G.PROFILES[G.SETTINGS.profile].consumeable_usage
				and G.PROFILES[G.SETTINGS.profile].consumeable_usage.c_Bakery_Astrology
				and G.PROFILES[G.SETTINGS.profile].consumeable_usage.c_Bakery_Astrology.count
			or 0
		) >= 10
	end,
}

local raw_level_up_hand = level_up_hand
function level_up_hand(card, hand, instant, amount, ...)
	if
		G.GAME.Bakery_charm == 'BakeryCharm_Bakery_MilkyWay'
		and card
		and card.config.center
		and card.config.center.set == 'Planet'
	then
		amount = (amount or 1) * G.Bakery_charm_area.cards[1].ability.extra
	end
	return raw_level_up_hand(card, hand, instant, amount, ...)
end

-- KEEP_LITE
function Bakery_API.milkyway_resample(center)
	-- END_KEEP_LITE
	if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_MilkyWay' and center.set == 'Tarot' then
		local _pool, _pool_key = get_current_pool('Planet', nil, nil, 'MilkyWay')
		center = pseudorandom_element(_pool, pseudoseed(_pool_key))
		local it = 1
		while center == 'UNAVAILABLE' do
			it = it + 1
			center = pseudorandom_element(_pool, pseudoseed(_pool_key .. '_resample' .. it))
		end

		center = G.P_CENTERS[center]
	end
	-- KEEP_LITE
	return center
end

-- END_KEEP_LITE

Bakery_API.Charm {
	key = 'Radiation',
	pos = { x = 4, y = 4 },
	atlas = 'Charms',
	unlocked = false,
	check_for_unlock = function()
		-- We love the moment before any cards are added to the deck at the start of the run in this household
		if G.GAME and G.hand and G.hand.cards and G.discard and G.discard.cards and G.deck and G.deck.cards then
			local any = #G.hand.cards + #G.discard.cards + #G.deck.cards ~= 0
			if G.GAME.Bakery_ever_had_any and not any then
				return true
			elseif not G.GAME.Bakery_ever_had_any and any then
				G.GAME.Bakery_ever_had_any = true
			end
		end
		return false
	end,

	calculate = function(_, _, context)
		if context.setting_blind then
			local count = math.ceil(#G.deck.cards / 2)
			local temp = {}
			for _, v in ipairs(G.deck.cards) do
				temp[#temp + 1] = v
			end
			table.sort(temp, function(a, b)
				return not a.playing_card or not b.playing_card or a.playing_card < b.playing_card
			end)
			pseudoshuffle(temp, pseudoseed 'BakeryCharm_Bakery_Radiation')

			local destroyed = {}
			for i = 1, count do
				destroyed[#destroyed + 1] = temp[i]
			end

			SMODS.destroy_cards(destroyed)
		end
	end,
}

local raw_Card_remove = Card.remove
function Card:remove(...)
	check_for_unlock { type = 'Bakery_nothing' }
	return raw_Card_remove(self, ...)
end

Bakery_API.Charm {
	key = 'Serpent',
	pos = { x = 0, y = 5 },
	atlas = 'Charms',
	unlocked = false,
	locked_loc_vars = function()
		return {
			vars = {
				G.P_BLINDS.bl_serpent.discovered and localize {
					type = 'name_text',
					key = 'bl_serpent',
					set = 'Blind',
				} or localize 'k_unknown',
			},
		}
	end,
	check_for_unlock = function(_, context)
		return context.Bakery_lost_to_blind == 'bl_serpent'
	end,
	unequip = function()
		G.hand.config.card_limits.blind_restriction = nil
	end,
}

loc_colour() -- Make sure the following table is initialized
G.ARGS.LOC_COLOURS.Bakery_serpent = G.P_BLINDS.bl_serpent.boss_colour

local raw_SMODS_blind_modifies_draw = SMODS.blind_modifies_draw
function SMODS.blind_modifies_draw(...)
	return G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Serpent' or raw_SMODS_blind_modifies_draw(...)
end

local raw_Game_update_game_over = Game.update_game_over
function Game:update_game_over(...)
	if not G.STATE_COMPLETE then
		check_for_unlock { Bakery_lost_to_blind = G.GAME.blind.config.blind.key }
	end
	return raw_Game_update_game_over(self, ...)
end

local resetting_round = false
local raw_new_round = new_round
function new_round(...)
	resetting_round = true
	local ret = raw_new_round(...)
	G.E_MANAGER:add_event(Event {
		blocking = false,
		func = function()
			resetting_round = false
			G.HUD:recalculate()
			return true
		end,
	})
	return ret
end

local raw_G_FUNCS_cash_out = G.FUNCS.cash_out
function G.FUNCS.cash_out(...)
	resetting_round = true
	local ret = raw_G_FUNCS_cash_out(...)
	G.E_MANAGER:add_event(Event {
		blocking = false,
		func = function()
			resetting_round = false
			G.HUD:recalculate()
			return true
		end,
	})
	return ret
end

local raw_recursive_table_cull = recursive_table_cull
function recursive_table_cull(data, ...)
	local orig = (getmetatable(data) or {}).__Bakery_orig
	if orig then
		return raw_recursive_table_cull(orig, ...)
	end
	return raw_recursive_table_cull(data, ...)
end

local raw_G_FUNCS_draw_from_deck_to_hand = G.FUNCS.draw_from_deck_to_hand
function G.FUNCS.draw_from_deck_to_hand(...)
	local ret = { raw_G_FUNCS_draw_from_deck_to_hand(...) }
	if G.GAME.current_round.hands_left < 1 then
		G.E_MANAGER:add_event(Event {
			blocking = false,
			func = function()
				G.STATE = G.STATES.NEW_ROUND
				G.STATE_COMPLETE = false
				return true
			end,
		})
		return true
	end
	return unpack(ret)
end

local raw_UIBox_calculate_xywh = UIBox.calculate_xywh
function UIBox:calculate_xywh(node, ...)
	local ret = { raw_UIBox_calculate_xywh(self, node, ...) }
	local function is(id)
		local el = G.HUD:get_UIE_by_ID(id).parent
		if id == 'Bakery_bubble_fruit' and not el.states.Bakery_hidden then
			el.states.Bakery_hidden = true
			if G.GAME.Bakery_charm ~= 'BakeryCharm_Bakery_BubbleFruit' then
				el.states.visible = false
			end
		end
		return node == el and not el.states.visible
	end
	local x, y = pcall(function()
		return is 'Bakery_bubble_fruit' or is 'hud_hands'
	end)
	if x and y then
		return ret[1], 0
	end
	return unpack(ret)
end

local raw_create_UIBox_HUD = create_UIBox_HUD
function create_UIBox_HUD(...)
	local ret = raw_create_UIBox_HUD(...)
	local round = (
		((((((((ret or {}).nodes or {})[1] or {}).nodes or {})[1] or {}).nodes or {})[5] or {}).nodes or {})[2] or {}
	).nodes or {}
	table.insert(round, 2, {
		n = G.UIT.R,
		config = { align = 'cm' },
		nodes = {
			{
				n = G.UIT.C,
				config = {
					id = 'Bakery_bubble_fruit',
					align = 'cm',
					padding = 0.05,
					minw = 1.45 * 2 + 0.13,
					colour = G.C.DYN_UI.BOSS_MAIN,
					emboss = 0.05,
					r = 0.1,
				},
				nodes = {
					{
						n = G.UIT.R,
						config = { align = 'cm', minh = 0.33, maxw = 1.35 * 2 + 0.13 },
						nodes = {
							{
								n = G.UIT.T,
								config = {
									text = localize 'k_Bakery_hud_hands_and_discards',
									scale = 0.85 * 0.4,
									colour = G.C.UI.TEXT_LIGHT,
									shadow = true,
								},
							},
						},
					},
					{
						n = G.UIT.R,
						config = {
							align = 'cm',
							r = 0.1,
							minw = 1.2 * 2 + 0.13 + 0.15,
							colour = G.C.DYN_UI.BOSS_DARK,
						},
						nodes = {
							{
								n = G.UIT.O,
								config = {
									object = DynaText {
										string = {
											{ ref_table = G.GAME.current_round, ref_value = 'hands_left' },
										},
										font = G.LANGUAGES['en-us'].font,
										colours = { G.C.PURPLE },
										shadow = true,
										rotate = true,
										scale = 2 * 0.4,
									},
									id = 'Bakery_bubble_fruit_UI_count',
								},
							},
						},
					},
				},
			},
		},
	})
	return ret
end

Bakery_API.Charm {
	key = 'BubbleFruit',
	pos = { x = 1, y = 5 },
	atlas = 'Charms',
	unlocked = false,
	locked_loc_vars = function()
		return { vars = { 15 } }
	end,
	check_for_unlock = function()
		return G.GAME.current_round.hands_left >= 15
		-- local x, y = pcall(function()
		-- end)
		-- return x and y
	end,
	equip = function()
		local raw_current = G.GAME.current_round
		G.GAME.current_round = setmetatable({}, {
			__index = function(_, k)
				if k == 'discards_left' or k == 'hands_left' then
					return raw_current.discards_left + raw_current.hands_left
				end
				if k == 'discards_used' or k == 'hands_played' then
					return raw_current.discards_used + raw_current.hands_played
				end
				return raw_current[k]
			end,
			__newindex = function(_, k, v)
				if resetting_round then
					raw_current[k] = v
					return
				end
				if k == 'discards_left' then
					raw_current.discards_left = v - raw_current.hands_left
					return
				end
				if k == 'hands_left' then
					raw_current.hands_left = v - raw_current.discards_left
					return
				end
				if k == 'discards_used' then
					raw_current.discards_used = v - raw_current.hands_played
					return
				end
				if k == 'hands_played' then
					raw_current.hands_played = v - raw_current.discards_used
					return
				end
				raw_current[k] = v
			end,
			__Bakery_orig = raw_current,
			__pairs = function()
				return function(_, k)
					local nk = next(raw_current, k)
					return nk, nk and G.GAME.current_round[nk]
				end
			end,
		})
		G.E_MANAGER:add_event(Event {
			func = function()
				G.HUD:get_UIE_by_ID('hud_hands').parent.states.visible = false
				G.HUD:get_UIE_by_ID('Bakery_bubble_fruit').parent.states.visible = true
				G.HUD:get_UIE_by_ID('Bakery_bubble_fruit_UI_count').config.object.config.string[1].ref_table =
					G.GAME.current_round
				G.HUD:recalculate()
				return true
			end,
		})
	end,
	unequip = function()
		local orig = (getmetatable(G.GAME.current_round) or {}).__Bakery_orig
		if orig then
			G.GAME.current_round = orig
		else
			sendErrorMessage('Unequipping Bubble Fruit failed!', 'Bakery')
		end
		G.E_MANAGER:add_event(Event {
			func = function()
				G.HUD:get_UIE_by_ID('hud_hands').parent.states.visible = true
				G.HUD:get_UIE_by_ID('Bakery_bubble_fruit').parent.states.visible = false
				G.HUD:recalculate()
				return true
			end,
		})
	end,
	load = function(self)
		if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_BubbleFruit' then
			self:equip()
		end
	end,
}

Bakery_API.Charm {
	key = 'Fractal',
	pos = { x = 2, y = 5 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = { x = 0, d = 1 } },
	locked_loc_vars = function()
		return { vars = { 100 } }
	end,
	check_for_unlock = function()
		return ((G.GAME or {}).dollars or 0) <= -100
	end,
	loc_vars = function(self, info_queue, card)
		return { vars = { card.ability.extra.x, card.ability.extra.d } }
	end,
	calc_dollar_bonus = function(self, card)
		return card.ability.extra.x
	end,
	calculate = function(self, card, context)
		if context.end_of_round and not context.game_over and context.main_eval then
			SMODS.scale_card(card, {
				ref_value = 'x',
				scalar_value = 'd',
				message_colour = G.C.MONEY,
			})
		end
	end,
}

Bakery_API.Charm {
	key = 'PieChart',
	pos = { x = 3, y = 5 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = 3 },
	locked_loc_vars = function()
		return { vars = { localize('c_Bakery_Sprint', 'challenge_names') } }
	end,
	check_for_unlock = function()
		local x, y = pcall(function()
			return G.PROFILES[G.SETTINGS.profile].challenge_progress.completed.c_Bakery_Sprint
		end)
		return x and y
	end,
	loc_vars = function(self, info_queue, card)
		return { vars = { card.ability.extra } }
	end,
	equip = function(self, card)
		G.GAME.round_resets.Bakery_extra_blind_tags = {}
		local ebt = G.GAME.round_resets.Bakery_extra_blind_tags
		ebt.Small = {}
		ebt.Big = {}
		for _ = 2, card.ability.extra do
			ebt.Small[#ebt.Small + 1] = get_next_tag_key()
			ebt.Big[#ebt.Big + 1] = get_next_tag_key()
		end
	end,
}

local raw_G_FUNCS_cash_out = G.FUNCS.cash_out
function G.FUNCS.cash_out(...)
	if G.GAME.Bakery_charm == 'BakeryCharm_Bakery_PieChart' and G.GAME.round_resets.blind_states.Boss == 'Defeated' then
		local ebt = G.GAME.round_resets.Bakery_extra_blind_tags
		ebt.Small = {}
		ebt.Big = {}
		for _ = 2, G.Bakery_charm_area.cards[1].ability.extra do
			ebt.Small[#ebt.Small + 1] = get_next_tag_key()
			ebt.Big[#ebt.Big + 1] = get_next_tag_key()
		end
	end
	return raw_G_FUNCS_cash_out(...)
end

local raw_G_FUNCS_blind_choice_handler = G.FUNCS.blind_choice_handler
function G.FUNCS.blind_choice_handler(e, ...)
	if
		not e.config.ref_table.run_info
		and G.blind_select
		and G.blind_select.VT.y < 10
		and e.config.id
		and G.blind_select_opts[string.lower(e.config.id)]
		and (
			(e.config.ref_table.deck ~= 'on' and e.config.id == G.GAME.blind_on_deck)
			or (e.config.ref_table.deck ~= 'off' and e.config.id ~= G.GAME.blind_on_deck)
		)
	then
		local _super_container = e.UIBox:get_UIE_by_ID 'Bakery_tag_super_container'
		if _super_container then
			_super_container.states.visible = true
		end
		if e.config.id == G.GAME.blind_on_deck then
			if _super_container then
				_super_container.children[2].config.colour = G.C.BLACK
				for i = 1, G.Bakery_charm_area.cards[1].ability.extra - 1 do
					local _tag = e.UIBox:get_UIE_by_ID('tag_' .. e.config.id .. '_Bakery_extra_' .. i)
					_tag.children[2].config.button = 'skip_blind'
					_tag.children[2].config.hover = true
					_tag.children[2].config.colour = G.C.RED
					_tag.children[2].children[1].config.colour = G.C.UI.TEXT_LIGHT
					local _sprite = _tag.config.ref_table
					_sprite.config.force_focus = nil
				end
			end
		elseif e.config.id ~= G.GAME.blind_on_deck then
			if _super_container then
				_super_container.children[2].config.colour = nil
				for i = 1, G.Bakery_charm_area.cards[1].ability.extra - 1 do
					local _tag_container = e.UIBox:get_UIE_by_ID('tag_container_Bakery_extra_' .. i)
					local _tag = e.UIBox:get_UIE_by_ID('tag_' .. e.config.id .. '_Bakery_extra_' .. i)
					if
						G.GAME.round_resets.blind_states[e.config.id] == 'Skipped'
						or G.GAME.round_resets.blind_states[e.config.id] == 'Defeated'
					then
						_tag_container.children[1]:set_role { xy_bond = 'Weak' }
						_tag_container.children[1]:align(0, 10)
						_super_container.children[1]:set_role { xy_bond = 'Weak' }
						_super_container.children[1]:align(0, 10)
					end
					_tag.children[2].config.button = nil
					_tag.children[2].config.hover = false
					_tag.children[2].children[1].config.colour = G.C.UI.TEXT_INACTIVE
					local _sprite = _tag.config.ref_table
					_sprite.config.force_focus = true
				end
			end
		end
	end
	return raw_G_FUNCS_blind_choice_handler(e, ...)
end

local raw_create_UIBox_blind_tag = create_UIBox_blind_tag
function create_UIBox_blind_tag(kind, run_info, ...)
	local ret = raw_create_UIBox_blind_tag(kind, run_info, ...)
	if ret and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_PieChart' then
		ret.nodes[2].config.padding = nil
		ret.nodes[1] = { n = G.UIT.R }
		local c = ret.nodes[2].nodes[1].config
		if c.minh then
			c.minh = 0.8
		end

		ret = {
			n = G.UIT.C,
			config = { id = 'Bakery_tag_super_container', align = 'cm' },
			nodes = {
				{ n = G.UIT.R, config = { align = 'cm', minh = 0.1 } },
				{
					n = G.UIT.R,
					config = { align = 'cm', r = 0.1, padding = 0.1 },
					nodes = {
						{
							n = G.UIT.C,
							config = { align = 'cm' },
							nodes = { ret },
						},
					},
				},
			},
		}
		local tags = G.GAME.round_resets.Bakery_extra_blind_tags[kind]
		for i, tag in ipairs(tags) do
			local _tag = Tag(tag, nil, kind)
			local _tag_ui, _tag_sprite = _tag:generate_UI()
			_tag_sprite.states.collide.can = not not run_info

			ret.nodes[2].nodes[1].nodes[#ret.nodes[2].nodes[1].nodes + 1] = { n = G.UIT.R, config = { minh = 0.1 } }
			ret.nodes[2].nodes[1].nodes[#ret.nodes[2].nodes[1].nodes + 1] = {
				n = G.UIT.R,
				config = { id = 'tag_container_Bakery_extra_' .. i, ref_table = _tag, align = 'cm' },
				nodes = {
					{
						n = G.UIT.R,
						config = {
							id = 'tag_' .. kind .. '_Bakery_extra_' .. i,
							align = 'cm',
							r = 0.1,
							minw = 1,
							can_collide = true,
							ref_table = _tag_sprite,
						},
						nodes = {
							{
								n = G.UIT.C,
								config = { id = 'tag_desc_Bakery_extra_' .. i, align = 'cm', minh = 0.8 },
								nodes = {
									_tag_ui,
								},
							},
							not run_info and {
								n = G.UIT.C,
								config = {
									align = 'cm',
									colour = G.C.UI.BACKGROUND_INACTIVE,
									minh = 0.6,
									maxh = 0.6,
									minw = 2,
									maxw = 2,
									padding = 0.07,
									r = 0.1,
									shadow = true,
									hover = true,
									one_press = true,
									button = 'skip_blind',
									func = 'hover_tag_proxy',
									ref_table = _tag,
								},
								nodes = {
									{
										n = G.UIT.T,
										config = {
											text = localize 'b_skip_blind',
											scale = 0.4,
											colour = G.C.UI.TEXT_INACTIVE,
										},
									},
								},
							} or {
								n = G.UIT.C,
								config = {
									align = 'cm',
									padding = 0.1,
									emboss = 0.05,
									colour = mix_colours(G.C.BLUE, G.C.BLACK, 0.4),
									r = 0.1,
									maxw = 2,
								},
								nodes = {
									{
										n = G.UIT.T,
										config = { text = localize 'b_skip_reward', scale = 0.35, colour = G.C.WHITE },
									},
								},
							},
						},
					},
				},
			}
		end
	end
	return ret
end

Bakery_API.Charm {
	key = 'Revolve',
	pos = { x = 4, y = 5 },
	atlas = 'Charms',
	unlocked = true,
	calculate = function(self, card, context)
		if context.skipping_booster and SMODS.OPENED_BOOSTER.cost > 0 then
			return { dollars = SMODS.OPENED_BOOSTER.cost }
		end
	end,
}

Bakery_API.Charm {
	key = 'Toadem',
	pos = { x = 0, y = 6 },
	atlas = 'Charms',
	unlocked = false,
	config = { extra = 3 },
	loc_vars = function(self, info_queue, card)
		return { vars = { card.ability.extra } }
	end,
	locked_loc_vars = function()
		return { vars = { 3 } }
	end,
	check_for_unlock = function(self, context)
		if context.type == 'hand' and #context.full_hand == 3 then
			---@param a Card
			---@param b Card
			local function matches(a, b)
				return not SMODS.has_no_rank(a)
					and not SMODS.has_no_rank(b)
					and a.base.value == b.base.value
					and (a:is_suit(b.base.suit) or b:is_suit(a.base.suit))
			end
			return matches(context.full_hand[1], context.full_hand[2])
				and matches(context.full_hand[2], context.full_hand[3])
				and matches(context.full_hand[3], context.full_hand[1])
		end
	end,
	calculate = function(self, card, context)
		if context.destroy_card and context.cardarea == G.play then
			local threes = all_suits(card.ability.extra, context.scoring_hand)
			for _, t in pairs(threes) do
				for _, c in pairs(t) do
					if c == context.destroy_card then
						return { remove = true }
					end
				end
			end
		end
	end,
}

if next(SMODS.find_mod 'RevosVault') then
	Bakery_API.Charm {
		key = 'PrintError',
		pos = {
			x = 0,
			y = 2,
		},
		atlas = 'Charms',
		unlocked = false,
		locked_loc_vars = function()
			return {
				vars = { 5 },
			}
		end,
		check_for_unlock = function()
			if not G.consumeables or #G.consumeables.cards < 5 then
				return false
			end
			local count = 0
			for _, v in ipairs(G.consumeables.cards) do
				if v.config.center.set == 'EnchancedDocuments' then
					count = count + 1
					if count >= 5 then
						return true
					end
				end
			end
			return false
		end,
	}
end

if next(SMODS.find_mod 'MoreFluff') then
	Bakery_API.Charm {
		key = 'Posterization',
		pos = {
			x = 1,
			y = 2,
		},
		atlas = 'Charms',
		unlocked = false,
		locked_loc_vars = function()
			return {
				vars = { 20 },
			}
		end,
		check_for_unlock = function(_, args)
			if args.type == 'mf_ten_colour_rounds' then
				for _, v in pairs(G.consumeables.cards) do
					if v.config.center.set == 'Colour' and v.ability.val >= 20 then
						return true
					end
				end
			end
			return false
		end,
		in_pool = function()
			return SMODS.Mods.MoreFluff.config['Colour Cards']
		end,
		equip = function()
			for _, a in pairs(G.I.CARDAREA) do
				for _, c in pairs(a.cards) do
					if c.config and c.config.center and c.config.center.set == 'Colour' then
						a:change_size(0.5)
					end
				end
			end
		end,
		unequip = function()
			for _, a in pairs(G.I.CARDAREA) do
				for _, c in pairs(a.cards) do
					if c.config and c.config.center and c.config.center.set == 'Colour' then
						a:change_size(-0.5)
					end
				end
			end
		end,
	}

	local raw_CardArea_emplace = CardArea.emplace
	function CardArea:emplace(card, ...)
		local ret = { raw_CardArea_emplace(self, card, ...) }
		if
			G.GAME
			and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Posterization'
			and card
			and card.config.center
			and card.config.center.set == 'Colour'
		then
			self.config.card_limit = self.config.card_limit + 0.5
		end
		return unpack(ret)
	end

	local raw_CardArea_remove_card = CardArea.remove_card
	function CardArea:remove_card(card, ...)
		local ret = { raw_CardArea_remove_card(self, card, ...) }
		if
			G.GAME
			and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Posterization'
			and card
			and card.config.center
			and card.config.center.set == 'Colour'
		then
			self.config.card_limit = self.config.card_limit - 0.5
		end
		return unpack(ret)
	end

	local raw_CardArea_update = CardArea.update
	function CardArea:update(...)
		local ret = { raw_CardArea_update(self, ...) }
		if G.GAME and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Posterization' then
			local x = 0
			for _, v in pairs(self.cards) do
				if v.config.center.set == 'Colour' then
					x = x + 0.5
				end
			end
			self.config.card_count = self.config.card_count - x
		end
		return unpack(ret)
	end

	local raw_CardArea_draw = CardArea.draw
	function CardArea:draw(...)
		if self.children.area_uibox and G.GAME and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Posterization' then
			local el = self.children.area_uibox:get_UIE_by_ID 'Bakery_card_limit_text'
			if el then
				el.config.ref_value = 'Bakery_visual_card_limit'
			end
			local x = 0
			for _, v in pairs(self.cards) do
				if v.config.center.set == 'Colour' then
					x = x + 0.5
				end
			end
			self.config.card_count = #self.cards - x
			self.config.Bakery_visual_card_limit = self.config.card_limit - x
		end
		return raw_CardArea_draw(self, ...)
	end
end

if next(SMODS.find_mod 'Cryptid') then
	Bakery_API.Charm {
		key = 'Marm',
		pos = {
			x = 2,
			y = 2,
		},
		atlas = 'Charms',
		unlocked = false,
		check_for_unlock = function(_, args)
			if args.type == 'win' then
				for k, v in pairs(G.GAME.hands) do
					if k ~= 'Pair' and v.played ~= 0 then
						return false
					end
				end
				return true
			end
			return false
		end,
		in_pool = function()
			return G.P_CENTERS.set_cry_m
		end,
	}

	local raw_evaluate_poker_hand = evaluate_poker_hand
	function evaluate_poker_hand(cards, ...)
		local ret = raw_evaluate_poker_hand(cards, ...)
		if G.GAME and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_Marm' then
			local any = false
			for k in pairs(ret) do
				if #ret[k] > 0 then
					any = true
				end
				ret[k] = {}
			end
			if any then
				ret.Pair = { cards }
			end
		end
		return ret
	end

	Bakery_API.Charm {
		key = 'DuctTape',
		pos = {
			x = 3,
			y = 2,
		},
		atlas = 'Charms',
	}

	local raw_get_weight = SMODS.Rarities.Common.get_weight
	SMODS.Rarity:take_ownership('Common', {
		get_weight = function(...)
			return G.GAME and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_DuctTape' and 0 or raw_get_weight(...)
		end,
	}, true)
	local raw_get_weight = SMODS.Rarities.Uncommon.get_weight
	SMODS.Rarity:take_ownership('Uncommon', {
		get_weight = function(...)
			return G.GAME and G.GAME.Bakery_charm == 'BakeryCharm_Bakery_DuctTape' and 0 or raw_get_weight(...)
		end,
	}, true)
end

if next(SMODS.find_mod 'GARBPACK') then -- Garbshit
	Bakery_API.credit(Bakery_API.Charm {
		key = 'Virus',
		pos = {
			x = 4,
			y = 2,
		},
		atlas = 'Charms',
		artist = 'Jack5',
		coder = 'Jack5',
		idea = 'Jack5',
		unlocked = false,
		loc_vars = function(_, info_queue)
			info_queue[#info_queue + 1] = G.P_CENTERS['m_garb_infected']
		end,
		calculate = function(_, card, context)
			if context.after and not card.debuff and #G.hand.cards >= 1 then
				local uninfected_cards = {}
				for i = 1, #G.hand.cards do
					if G.hand.cards[i].ability.name ~= 'm_garb_infected' then
						table.insert(uninfected_cards, G.hand.cards[i])
					end
				end
				if #uninfected_cards == 0 then
					return
				end
				local infect_card = pseudorandom_element(uninfected_cards, pseudoseed 'TrashHumor')
				G.E_MANAGER:add_event(Event {
					trigger = 'after',
					delay = 0,
					func = function()
						infect_card:set_ability(G.P_CENTERS['m_garb_infected'])
						infect_card.justinfected = true -- Unused, also set by Garbshit
						play_sound('garb_infect', 0.9 + math.random() * 0.1, 0.8)
						G.Bakery_charm_area.cards[1]:juice_up(0.3, 0.4)
						infect_card:juice_up(0.3, 0.4)
						return true
					end,
				})
				delay(0.6)
				return
			end
		end,
		check_for_unlock = function()
			if G.playing_cards and #G.playing_cards >= 1 then
				for i = 1, #G.playing_cards do
					if G.playing_cards[i].ability.name ~= 'm_garb_infected' then
						return false
					end
				end
				return true
			end
		end,
	})
end
