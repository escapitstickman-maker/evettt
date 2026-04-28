-- FOB Lojistik Sistemi - Konfigürasyon
-- Dış bağımlılık YOK

FOB_TEAMS = {
    [1] = {
        name        = "Almanya",
        shortName   = "GER",
        flag        = "materials/fob/flags/germany.png",
        color       = Color(120, 120, 120, 255),
        accentColor = Color(50, 50, 200, 255),
    },
    [2] = {
        name        = "Kızıl Ordu",
        shortName   = "SOV",
        flag        = "materials/fob/flags/redarmy.png",
        color       = Color(180, 30, 30, 255),
        accentColor = Color(200, 50, 50, 255),
    },
}

-- DarkRP team.GetColor -> FOB takim ID
-- Kendi job renklerinize göre düzenleyin
FOB_TEAM_COLORS = {
    ["145 145 145 255"] = 1,  -- Almanya (gri)
    ["255 0 0 255"]     = 2,  -- Kızıl Ordu (kırmızı)
}

FOB_RESOURCES = {
    yakit = {
        displayName = "Yakıt",
        icon        = "materials/fob/res/fuel.png",
        color       = Color(230, 150, 30),
        maxStack    = 10000,
        maxFOB      = 2000,
        maxCarry    = 500,
        maxVehicle  = 3000,
    },
    asker = {
        displayName = "Asker",
        icon        = "materials/fob/res/manpower.png",
        color       = Color(60, 180, 80),
        maxStack    = 5000,
        maxFOB      = 1000,
        maxCarry    = 0,
        maxVehicle  = 0,
    },
    celik = {
        displayName = "Çelik",
        icon        = "materials/fob/res/steel.png",
        color       = Color(130, 180, 210),
        maxStack    = 8000,
        maxFOB      = 2000,
        maxCarry    = 300,
        maxVehicle  = 2000,
    },
    cephane = {
        displayName = "Cephane",
        icon        = "materials/fob/res/ammo.png",
        color       = Color(220, 220, 50),
        maxStack    = 15000,
        maxFOB      = 3000,
        maxCarry    = 400,
        maxVehicle  = 4000,
    },
    ikmal = {
        displayName = "İkmal",
        icon        = "materials/fob/res/supply.png",
        color       = Color(180, 100, 220),
        maxStack    = 6000,
        maxFOB      = 1500,
        maxCarry    = 200,
        maxVehicle  = 2500,
    },
}

FOB_RESOURCE_ORDER = { "yakit", "asker", "celik", "cephane", "ikmal" }

FOB_STARTING_RESOURCES = {
    yakit   = 3000,
    asker   = 2000,
    celik   = 2000,
    cephane = 5000,
    ikmal   = 2000,
}

FOB_PRODUCTION_INTERVAL = 60
FOB_PRODUCTION = {
    yakit   = 150,
    asker   = 80,
    celik   = 100,
    cephane = 200,
    ikmal   = 80,
}

FOB_UPKEEP_PER_FOB = {
    yakit   = 20,
    asker   = 10,
    celik   = 5,
    cephane = 15,
    ikmal   = 10,
}

FOB_COSTS = {
    spawn = { asker = 5, ikmal = 2 },
    construct = { celik = 30, yakit = 10 },
    fob_deploy = { celik = 500, yakit = 200, ikmal = 300 },
    fob_repair_per_100hp = { celik = 50, ikmal = 20 },
    vehicle_refuel = { yakit = 200 },
}

FOB_LEVELS = {
    [1] = { name = "İleri Karakol", maxHealth = 500,  areaRadius = 1500, upgradeRequired = nil },
    [2] = { name = "Taktik Üs",    maxHealth = 1000, areaRadius = 2500,
        upgradeRequired = { celik = 800, yakit = 400, ikmal = 300 } },
    [3] = { name = "Ana Üs",       maxHealth = 2000, areaRadius = 4000,
        upgradeRequired = { celik = 2000, yakit = 1000, ikmal = 800, cephane = 500 } },
}

FOB_LOGISTICS_VEHICLES = {
    "simfphys_vodkatruck",
    "simfphys_yag10",
    "sim_fphy_codww2opel",
    "simfphys_ChevyG7107",
}

FOB_CONFIG = {
    captureTime      = 90,
    captureAttackers = 3,
    fobMaxHealth     = 1000,
    transferRadius   = 300,
    vehicleLoadRadius = 200,
    debugMode        = false,
}
