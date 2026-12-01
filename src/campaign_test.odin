package main
import "core:testing"
@(test) // The player should not lose any resources when moving to the next level (resource carry-over).
campaign_resources_carry_to_next_level :: proc(t: ^testing.T) { 
	campaign := Campaign_State{
		health = 75,
		ammo   = 42,
		lasers = 2,
	}

	next_campaign := campaign_state_for_next_level(campaign)

	testing.expect_value(t, next_campaign.health, 75)
	testing.expect_value(t, next_campaign.ammo, 42)
	testing.expect_value(t, next_campaign.lasers, 2)
}

@(test) // Supply drops should only reward the player once.
supply_drops_reward_once :: proc(t: ^testing.T) {
	campaign := Campaign_State{
		health = 50,
		ammo   = 20,
		fuel   = 25,
		lasers = 0,
	}
	drops := [4]Level2_Supply_Drop{
		{reward = .Ammo},
		{reward = .Fuel},
		{reward = .Health},
		{reward = .Laser},
	}

	for &drop in drops {
		_, _, collected := collect_supply_drop(&campaign, &drop)
		testing.expect_value(t, collected, true)
	}

	testing.expect_value(t, campaign.ammo, 120)
	testing.expect_value(t, campaign.fuel, 100.0)
	testing.expect_value(t, campaign.health, 100)
	testing.expect_value(t, campaign.lasers, 1)

	for &drop in drops {
		_, _, collected := collect_supply_drop(&campaign, &drop)
		testing.expect_value(t, collected, false)
	}

	// A second collection attempt must not change any campaign resource.
	testing.expect_value(t, campaign.ammo, 120)
	testing.expect_value(t, campaign.fuel, 100.0)
	testing.expect_value(t, campaign.health, 100)
	testing.expect_value(t, campaign.lasers, 1)
}

@(test) // Level 5 fuel should fall back to full only when empty.
level5_fuel_falls_back_to_full_only_when_empty :: proc(t: ^testing.T) {
	empty_campaign := Campaign_State{fuel = 0}
	ensure_level5_fuel(&empty_campaign)
	testing.expect_value(t, empty_campaign.fuel, 100.0)

	partially_fueled_campaign := Campaign_State{fuel = 45.0}
	ensure_level5_fuel(&partially_fueled_campaign)
	testing.expect_value(t, partially_fueled_campaign.fuel, 45.0)
}
