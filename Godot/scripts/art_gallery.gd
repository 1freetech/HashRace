extends Node2D

# v0.206 A plain board that draws the game's vehicle and building art side
# by side for review shots (capture_art_gallery.gd). `page` picks the set.

const GridScenery = preload("res://scripts/grid_scenery.gd")
const PortScenery = preload("res://scripts/port_scenery.gd")
const FrontierScenery = preload("res://scripts/frontier_scenery.gd")
const RidgeScenery = preload("res://scripts/ridge_scenery.gd")
const HubScenery = preload("res://scripts/hub_scenery.gd")
const VehicleArt = preload("res://scripts/vehicle_art.gd")
const Vehicles = preload("res://systems/vehicles.gd")

var page := "vehicles"
var t := 0.0
var figure: Texture2D

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, Vector2(1920, 1080)), Color("6f9a55"), true)
	match page:
		"vehicles":
			for row in range(3):
				var y := 230.0 + float(row) * 280.0
				draw_rect(Rect2(Vector2(0, y - 80.0), Vector2(1440, 96.0)), Color("3a3d40"), true)
				draw_rect(Rect2(Vector2(0, y - 36.0), Vector2(1440, 3.0)), Color("e0b12a"), true)
			GridScenery.draw_road_vehicle(self, Vector2(150, 230), true, "car", Color("c8402e"), t, true)
			GridScenery.draw_road_vehicle(self, Vector2(420, 230), false, "car", Color("2a5d8f"), t, false)
			GridScenery.draw_road_vehicle(self, Vector2(760, 230), true, "van", Color("e9ecef"), t, true)
			GridScenery.draw_road_vehicle(self, Vector2(1100, 230), true, "car", Color("e6e6e0"), t, false)
			GridScenery.draw_road_vehicle(self, Vector2(1330, 230), false, "car", Color("3d7a4a"), t, false)
			GridScenery.draw_road_vehicle(self, Vector2(260, 510), true, "bus", Color("2f7d9a"), t, true)
			PortScenery.draw_road_truck(self, Vector2(1020, 510), false, Color("e6e6e0"), Color("2a5d8f"), t, true)
			FrontierScenery.draw_tanker(self, Vector2(260, 790), true, Color("c8402e"), t, true)
			PortScenery.draw_road_truck(self, Vector2(1020, 790), true, Color("c8402e"), Color("b23a2e"), t, true)
		"riders":
			# Shot at 2x camera zoom: this page spans 720 x 450.
			draw_rect(Rect2(Vector2(0, 0), Vector2(720, 450)), Color("8d918a"), true)
			var row1 := ["right", "left", "down", "up"]
			for i in range(4):
				VehicleArt.draw_ride(self, Vector2(90.0 + float(i) * 120.0, 190), "motorcycle", row1[i], Color("d8483a"), t, true, figure)
			# The motorcycle with no rider, both sides.
			VehicleArt.draw_ride(self, Vector2(110.0, 400), "motorcycle", "right", Color("d8483a"), t, false, null)
			VehicleArt.draw_ride(self, Vector2(250.0, 400), "motorcycle", "left", Color("2a5d8f"), t, false, null)
			VehicleArt.draw_ride(self, Vector2(370.0, 400), "motorcycle", "down", Color("2a5d8f"), t, false, null)
			VehicleArt.draw_ride(self, Vector2(470.0, 400), "motorcycle", "up", Color("2a5d8f"), t, false, null)
			VehicleArt.draw_ride(self, Vector2(620, 190), "car", "down", Color("2a5d8f"), t, true, figure)
			VehicleArt.draw_ride(self, Vector2(620, 400), "car", "up", Color("2a5d8f"), t, true, figure)
		"buildings":
			var y2 := 470.0
			draw_rect(Rect2(Vector2(0, y2), Vector2(1440, 430)), Color("8d918a"), true)
			PortScenery.draw_warehouse(self, Vector2(190, y2), 300.0, 100.0, 34.0, "VANTABLOCK FREIGHT", Color("2a5d8f"), font, 3)
			RidgeScenery.draw_glass_tower(self, Vector2(540, y2), 170.0, 260.0, "stepped", "teal", "VANTABLOCK", t, font)
			HubScenery.draw_data_center(self, Vector2(880, y2), 260.0, "VANTABLOCK AI", Color("ff7a1a"), t, font)
			HubScenery.draw_greenhouse(self, Vector2(1240, y2), 280.0, "VANTABLOCK GREENS", 3, t, font)
			HubScenery.draw_diner(self, Vector2(220, 860), 260.0, "VANTABLOCK DINER", t, font)
			HubScenery.draw_gas_station(self, Vector2(700, 860), 320.0, "VANTABLOCK FUEL", t, font)
		"buildings2":
			# v0.208 The county hall, grid, farm, fab and port buildings.
			draw_rect(Rect2(Vector2(0, 360), Vector2(1920, 40)), Color("8d918a"), true)
			draw_rect(Rect2(Vector2(0, 700), Vector2(1920, 40)), Color("8d918a"), true)
			draw_rect(Rect2(Vector2(0, 1040), Vector2(1920, 40)), Color("8d918a"), true)
			GridScenery.draw_county_hall(self, Rect2(Vector2(20, 40), Vector2(400, 320)), t, font)
			GridScenery.draw_control_house(self, Vector2(560, 370), 200.0, 90.0, "CONTROL", font)
			GridScenery.draw_battery(self, Vector2(760, 370), 3, t)
			GridScenery.draw_turbine_hall(self, Vector2(1150, 370), 440.0, 150.0, 70.0, "VANTABLOCK GAS", font)
			PortScenery.draw_semi_docked(self, Vector2(1250, 1050), Color("c8402e"), 128.0)
			PortScenery.draw_semi_docked(self, Vector2(1330, 1050), Color("2a5d8f"), 128.0)
			FrontierScenery.draw_barn(self, Vector2(170, 710), 260.0, "VANTABLOCK FARM", font)
			FrontierScenery.draw_farmhouse(self, Vector2(470, 710), 210.0, t)
			FrontierScenery.draw_cabin(self, Vector2(740, 710), 190.0, false, true, t, 3)
			FrontierScenery.draw_powerhouse(self, Vector2(1180, 710), 320.0, Vector2(1180, 420), "VANTABLOCK HYDRO", t, font)
			FrontierScenery.draw_cabin(self, Vector2(940, 1050), 190.0, true, false, t, 5)
			RidgeScenery.draw_fab_hall(self, Vector2(330, 1050), 540.0, 110.0, 100.0, "VANTABLOCK FAB", t, font)
		"cars":
			# v0.209 The car range, every model in all four facings.
			draw_rect(Rect2(Vector2(0, 0), Vector2(1440, 900)), Color("8d918a"), true)
			var models := ["hatch", "car", "pickup", "suv", "ev", "sports"]
			for i in range(models.size()):
				var col := Color(Vehicles.info(models[i])["color"])
				var y := 220.0 + float(i % 3) * 280.0
				var ox := 0.0 if i < 3 else 720.0
				var fx := [ox + 110.0, ox + 320.0, ox + 490.0, ox + 630.0]
				var facings := ["right", "left", "down", "up"]
				for j in range(4):
					VehicleArt.draw_ride(self, Vector2(fx[j], y), models[i], facings[j], col, t, false, figure, {"skin": Color("b87750"), "hair": Color("2e2c31"), "suit": Color("39ff14"), "lens": Color("39d0ff")})
