-- Скрипт для тестирования одежды из базы данных NPC для RedM
-- Команды:
-- /testclothes - показать список категорий
-- /testclothes [категория] - показать список предметов в категории
-- /testclothes [категория] [номер] - применить предмет по номеру
-- /testclothes search [название] - поиск предметов по названию
-- /testclothes random - случайный наряд
-- /testclothes reset - сбросить одежду

local ped = nil
local currentGender = nil -- Будет определяться автоматически при первом использовании

-- Вспомогательные функции RedM
function GetHashFromString(value)
    if type(value) == "string" then
        local number = tonumber(value)
        if number then return number end
        return joaat(value)
    end
    return value
end

function IsPedReadyToRender(ped)
    repeat Wait(0) until Citizen.InvokeNative(0xA0BC8FAED8CFEB3C, ped or PlayerPedId())
end

function UpdatePedVariation(ped)
    Citizen.InvokeNative(0xCC8CA3E88256E58F, ped or PlayerPedId(), false, true, true, true, false)
    Citizen.InvokeNative(0xAAB86462966168CE, ped or PlayerPedId(), true)
end

function RefreshMetaPedShopItems(ped)
    Citizen.InvokeNative(0x59BD177A1A48600A, ped or PlayerPedId(), 1)
end

function SetMetaPedTag(ped, drawable, albedo, normal, material, palette, tint0, tint1, tint2)
    Citizen.InvokeNative(0xBC6DF00D7A4A6819, ped, drawable, albedo, normal, material, palette, tint0, tint1, tint2)
end

function RemoveTagFromMetaPed(ped, hash)
    Citizen.InvokeNative(0xD710A5007C2AC539, ped or PlayerPedId(), hash, 0)
end

function ResetPedComponents(ped)
    Citizen.InvokeNative(0x8507BCB710FA6DC0, ped or PlayerPedId())
end

function ApplyShopItemToPed(comp, ped)
    Citizen.InvokeNative(0xD3A7B003ED343FD9, ped or PlayerPedId(), comp, false, false, false)
    Citizen.InvokeNative(0xD3A7B003ED343FD9, ped or PlayerPedId(), comp, false, true, false)
end

function UpdateShopItemWearableState(comp, wearable)
    -- comp - hash компонента (например, рубашки)
    -- wearable - hash wearable state для фикса
    Citizen.InvokeNative(0x66B957AAC2EAAEAB, PlayerPedId(), comp, wearable, 0, 1, 1)
end

function NativeSetPedComponentEnabled(ped, componentHash, immediately, isMultiplayer)
    Citizen.InvokeNative(0xD3A7B003ED343FD9, ped, componentHash, immediately, isMultiplayer, true)
end

function NativeHasPedComponentLoaded(ped)
    -- Проверяем, готов ли пед к рендерингу (компонент загружен)
    return Citizen.InvokeNative(0xA0BC8FAED8CFEB3C, ped) == 1
end

function SetModelAsNoLongerNeeded(modelHash)
    Citizen.InvokeNative(0x1A092BB0C3808B2E, modelHash)
end

-- Список доступных палитр
local AvailablePalettes = {
    "metaped_tint_animal",
    "metaped_tint_combined",
    "metaped_tint_combined_leather",
    "metaped_tint_eye",
    "metaped_tint_generic",
    "metaped_tint_generic_clean",
    "metaped_tint_generic_weathered",
    "metaped_tint_generic_worn",
    "metaped_tint_hair",
    "metaped_tint_hat",
    "metaped_tint_hat_clean",
    "metaped_tint_hat_weathered",
    "metaped_tint_hat_worn",
    "metaped_tint_horse",
    "metaped_tint_horse_leather",
    "metaped_tint_leather",
    "metaped_tint_makeup",
    "metaped_tint_mpadv",
    "metaped_tint_skirt_clean",
    "metaped_tint_skirt_weathered",
    "metaped_tint_skirt_worn",
}

-- Маппинг категорий к подходящим палитрам
local CategoryPalettes = {
    -- Шляпы и головные уборы
    hats = {"metaped_tint_hat", "metaped_tint_hat_clean", "metaped_tint_hat_weathered", "metaped_tint_hat_worn"},
    headwear = {"metaped_tint_hat", "metaped_tint_hat_clean", "metaped_tint_hat_weathered", "metaped_tint_hat_worn"},
    hatband = {"metaped_tint_hat", "metaped_tint_hat_clean", "metaped_tint_hat_weathered", "metaped_tint_hat_worn"},
    hat_accessories = {"metaped_tint_hat", "metaped_tint_hat_clean", "metaped_tint_hat_weathered", "metaped_tint_hat_worn"},
    
    -- Юбки
    skirts = {"metaped_tint_skirt_clean", "metaped_tint_skirt_weathered", "metaped_tint_skirt_worn"},
    
    -- Кожаные изделия
    gunbelts = {"metaped_tint_leather", "metaped_tint_combined_leather", "metaped_tint_horse_leather"},
    holsters_left = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    holsters_right = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    holsters_center = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    holsters_crossdraw = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    holsters_knife = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    holsters_quivers = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    belts = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    belt_buckles = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    gunbelt_accs = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    gloves = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    gauntlets = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    chaps = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    boots = {"metaped_tint_leather", "metaped_tint_combined_leather", "metaped_tint_generic"},
    boot_accessories = {"metaped_tint_leather", "metaped_tint_combined_leather"},
    
    -- Одежда
    coats = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    coats_closed = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    coats_heavy = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    ponchos = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    cloaks = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    capes = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    shirts_full = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    shirts_full_overpants = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    vests = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    pants = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    dresses = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    corsets = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    chemises = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    overalls_full = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    overalls_modular_lowers = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    overalls_modular_uppers = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    unionsuits_full = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    unionsuit_legs = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn"},
    
    -- Аксессуары
    accessories = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    neckwear = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    neckerchiefs = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    neckties = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    jewelry_necklaces = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    jewelry_rings = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    jewelry_rings_left = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    jewelry_rings_right = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    jewelry_bracelets = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    jewelry_earrings = {"metaped_tint_generic", "metaped_tint_generic_clean"},
    
    -- Специальные
    hair = {"metaped_tint_hair"},
    eyebrows = {"metaped_tint_hair"},
    eyes = {"metaped_tint_eye"},
    eyelashes = {"metaped_tint_makeup"},
    makeup = {"metaped_tint_makeup"},
    
    -- По умолчанию для всех остальных категорий
    default = {"metaped_tint_generic", "metaped_tint_generic_clean", "metaped_tint_generic_weathered", "metaped_tint_generic_worn", "metaped_tint_combined"},
}

-- Получить палитру и tints согласно категории
local function GetPaletteAndTintsByCategory(category)
    -- Получаем список палитр для категории
    local palettes = CategoryPalettes[category] or CategoryPalettes.default
    
    -- Выбираем случайную палитру из списка для этой категории
    local selectedPalette = palettes[math.random(#palettes)]
    local paletteHash = GetHashFromString(selectedPalette)
    
    -- Пробуем получить случайные tints из данных Tints
    local tint0 = 0
    local tint1 = 0
    local tint2 = 0
    
    if Tints and Tints[selectedPalette] and #Tints[selectedPalette] > 0 then
        -- Выбираем случайный вариант из доступных
        local randomTint = Tints[selectedPalette][math.random(#Tints[selectedPalette])]
        tint0 = randomTint.tint0 or 0
        tint1 = randomTint.tint1 or 0
        tint2 = randomTint.tint2 or 0
    else
        -- Если нет данных, используем случайные значения
        tint0 = math.random(0, 120)
        tint1 = math.random(0, 120)
        tint2 = math.random(0, 120)
    end
    
    return paletteHash, tint0, tint1, tint2
end

-- Получить текущий пол педа
local function GetPedGender(ped)
    if not ped then
        ped = PlayerPedId()
    end
    local isMale = Citizen.InvokeNative(0x9D252648778160DF, ped) -- IsPedMale
    local Gender = isMale and "male" or "female"
    return Gender
end

-- Получить компонент ID по категории
local function GetComponentIdByCategory(category, gender)
    if not AllComponentCategories[gender] then
        return nil
    end
    
    for componentId, catName in pairs(AllComponentCategories[gender]) do
        if catName == category then
            return componentId
        end
    end
    
    return nil
end

-- Получить hash компонента по имени
local function GetComponentHash(componentName)
    return GetHashFromString(componentName)
end


-- Получить список категорий
local function GetCategories(gender)
    local categories = {}
    local seen = {}
    
    if not gender then
        print("^1[ERROR] GetCategories: пол не указан")
        return categories
    end
    
    if not AllComponentCategories then
        print("^1[ERROR] GetCategories: AllComponentCategories не загружен")
        return categories
    end
    
    if not AllComponentCategories[gender] then
        print("^1[ERROR] GetCategories: категории для пола '" .. gender .. "' не найдены")
        return categories
    end
    
    for componentId, category in pairs(AllComponentCategories[gender]) do
        if category and not seen[category] then
            table.insert(categories, category)
            seen[category] = true
        end
    end
    
    table.sort(categories)
    return categories
end

-- Получить список компонентов в категории
local function GetComponentsInCategory(category, gender)
    if not ComponentsByCategory[gender] or not ComponentsByCategory[gender][category] then
        return {}
    end
    
    return ComponentsByCategory[gender][category]
end

-- Поиск компонентов по названию
local function SearchComponents(searchTerm, gender)
    local results = {}
    searchTerm = string.lower(searchTerm)
    
    if not MetaPedAssets[gender] then
        return results
    end
    
    for componentName, componentData in pairs(MetaPedAssets[gender]) do
        if string.find(string.lower(componentName), searchTerm) then
            table.insert(results, {
                name = componentName,
                category = componentData.category or "unknown"
            })
        end
    end
    
    return results
end

-- Применить компонент к педу используя SetMetaPedTag
-- Возвращает: success (bool), params (table с параметрами)
local function ApplyComponent(ped, componentName, gender)
    if not MetaPedAssets[gender] or not MetaPedAssets[gender][componentName] then
        print("^1Компонент не найден в базе данных: " .. componentName)
        return false, nil
    end
    
    local componentData = MetaPedAssets[gender][componentName]
    local category = componentData.category
    
    if not category then
        print("^1У компонента нет категории: " .. componentName)
        return false, nil
    end
    
    -- Убеждаемся, что пед готов к рендерингу
    IsPedReadyToRender(ped)
    
    -- Получаем hash компонента (drawable)
    local drawableHash = GetComponentHash(componentName)
    
    -- Получаем albedo, normal, material из данных компонента
    local albedoHash = 0
    local normalHash = 0
    local materialHash = 0
    
    if componentData.albedos and #componentData.albedos > 0 then
        albedoHash = GetComponentHash(componentData.albedos[1])
    end
    
    if componentData.normals and #componentData.normals > 0 then
        normalHash = GetComponentHash(componentData.normals[1])
    end
    
    if componentData.materials and #componentData.materials > 0 then
        materialHash = GetComponentHash(componentData.materials[1])
    end
    
    -- Получаем палитру и tints согласно категории
    local palette, tint0, tint1, tint2 = GetPaletteAndTintsByCategory(category)
    
    -- Получаем hash категории для wearableStateHash
    local wearableStateHash = GetHashFromString(category)
    
    -- Создаем таблицу с параметрами
    local params = {
        drawableHash = drawableHash,
        albedoHash = albedoHash,
        normalHash = normalHash,
        materialHash = materialHash,
        palette = palette,
        tint0 = tint0,
        tint1 = tint1,
        tint2 = tint2,
        componentName = componentName,
        category = category,
        wearableStateHash = wearableStateHash,
        shopItemHash = drawableHash
    }
    
    -- Применяем компонент через NativeSetPedComponentEnabled (как в примере)
    if drawableHash ~= 0 then
        -- Используем NativeSetPedComponentEnabled для применения компонента
        NativeSetPedComponentEnabled(ped, drawableHash, true, true)
        
        -- Ждем загрузки компонента
        while not NativeHasPedComponentLoaded(ped) do
            Wait(10)
        end
        
        -- Также применяем через SetMetaPedTag для правильного отображения цветов
        SetMetaPedTag(ped, drawableHash, albedoHash, normalHash, materialHash, palette, tint0, tint1, tint2)
        
        -- Освобождаем модель из памяти (как в примере)
        SetModelAsNoLongerNeeded(drawableHash)
        
        print("^2[DEBUG] Компонент применен через NativeSetPedComponentEnabled и SetMetaPedTag")
    end
    
    -- Обновляем параметры для вывода
    params.shopItemHash = drawableHash
    params.wearableStateHash = wearableStateHash
    
    -- Обновляем вариации педа
    UpdatePedVariation(ped)
    
    -- Обновляем магазинные предметы
    RefreshMetaPedShopItems(ped)
    
    return true, params
end

-- Вывести параметры применения компонента
local function PrintComponentParams(params)
    if not params then
        return
    end
    
    -- Функция для форматирования hex с учетом отрицательных чисел
    local function FormatHex(value)
        if value < 0 then
            -- Для отрицательных чисел используем 32-битное представление
            return string.format("0x%08X", value & 0xFFFFFFFF)
        else
            return string.format("0x%08X", value)
        end
    end
    
    print("^2=== Параметры применения одежды ===")
    print("^3Компонент:^7 " .. (params.componentName or "N/A"))
    print("^3Категория:^7 " .. (params.category or "N/A"))
    print("^3drawableHash:^7 " .. FormatHex(params.drawableHash) .. " (" .. params.drawableHash .. ")")
    print("^3albedoHash:^7 " .. FormatHex(params.albedoHash) .. " (" .. params.albedoHash .. ")")
    print("^3normalHash:^7 " .. FormatHex(params.normalHash) .. " (" .. params.normalHash .. ")")
    print("^3materialHash:^7 " .. FormatHex(params.materialHash) .. " (" .. params.materialHash .. ")")
    print("^3palette:^7 " .. FormatHex(params.palette) .. " (" .. params.palette .. ")")
    print("^3tint0:^7 " .. params.tint0)
    print("^3tint1:^7 " .. params.tint1)
    print("^3tint2:^7 " .. params.tint2)
    print("^3wearableStateHash:^7 " .. FormatHex(params.wearableStateHash) .. " (" .. params.wearableStateHash .. ") [категория: " .. (params.category or "N/A") .. "]")
    print("^3shopItemHash:^7 " .. FormatHex(params.shopItemHash) .. " (" .. params.shopItemHash .. ")")
    print("^2================================")
end

-- Показать список категорий
local function ShowCategories()
    local gender = currentGender
    local categories = GetCategories(gender)
    
    print("^2=== Категории одежды (" .. gender .. ") ===")
    for i, category in ipairs(categories) do
        local components = GetComponentsInCategory(category, gender)
        local count = #components
        print(string.format("^3[%d]^7 %s (%d предметов)", i, category, count))
    end
    print("^2Использование: /testclothes [категория] [номер]^7")
end

-- Показать компоненты в категории
local function ShowComponentsInCategory(category)
    local gender = currentGender
    local components = GetComponentsInCategory(category, gender)
    
    if #components == 0 then
        print("^1Категория не найдена или пуста: " .. category)
        return
    end
    
    print("^2=== " .. category .. " (" .. gender .. ") ===")
    for i, componentName in ipairs(components) do
        print(string.format("^3[%d]^7 %s", i, componentName))
    end
    print("^2Использование: /testclothes " .. category .. " [номер]^7")
end

-- Применить компонент по номеру
local function ApplyComponentByIndex(category, index)
    local gender = currentGender
    local components = GetComponentsInCategory(category, gender)
    
    if #components == 0 then
        print("^1Категория не найдена: " .. category)
        return
    end
    
    index = tonumber(index)
    if not index or index < 1 or index > #components then
        print("^1Неверный номер. Используйте число от 1 до " .. #components)
        return
    end
    
    local componentName = components[index]
    print("^2Применение: " .. componentName)
    
    local success, params = ApplyComponent(ped, componentName, gender)
    if success then
        print("^2Компонент применен успешно!")
        PrintComponentParams(params)
    else
        print("^1Ошибка применения компонента")
    end
end

-- Поиск компонентов
local function SearchComponentsByName(searchTerm)
    local gender = currentGender
    local results = SearchComponents(searchTerm, gender)
    
    if #results == 0 then
        print("^1Ничего не найдено для: " .. searchTerm)
        return
    end
    
    print("^2=== Результаты поиска: " .. searchTerm .. " ===")
    for i, result in ipairs(results) do
        print(string.format("^3[%d]^7 %s (категория: %s)", i, result.name, result.category))
    end
    print("^2Всего найдено: " .. #results)
end

-- Случайный наряд
local function ApplyRandomOutfit()
    local gender = currentGender
    local categories = GetCategories(gender)
    
    if #categories == 0 then
        print("^1Нет доступных категорий")
        return
    end
    
    print("^2Применение случайного наряда...")
    
    -- Важные категории для полного наряда
    local importantCategories = {"hats", "coats", "pants", "boots", "shirts_full", "vests", "gloves", "gunbelts"}
    
    -- Выбираем случайные компоненты из важных категорий
    local applied = 0
    for _, category in ipairs(importantCategories) do
        local components = GetComponentsInCategory(category, gender)
        if #components > 0 then
            local randomComponent = components[math.random(#components)]
            local success, params = ApplyComponent(ped, randomComponent, gender)
            if success then
                print("^3Применен:^7 " .. randomComponent)
                PrintComponentParams(params)
            end
            applied = applied + 1
            Wait(100) -- Небольшая задержка между применением
        end
    end
    
    -- Добавляем несколько случайных аксессуаров
    for i = 1, 3 do
        local randomCategory = categories[math.random(#categories)]
        local components = GetComponentsInCategory(randomCategory, gender)
        if #components > 0 then
            local randomComponent = components[math.random(#components)]
            local success, params = ApplyComponent(ped, randomComponent, gender)
            if success then
                print("^3Применен:^7 " .. randomComponent)
                PrintComponentParams(params)
            end
            applied = applied + 1
            Wait(100)
        end
    end
    
    UpdatePedVariation(ped)
    print("^2Применено компонентов: " .. applied)
end

-- Сбросить одежду
local function ResetClothing()
    ResetPedComponents(ped)
    UpdatePedVariation(ped)
    print("^2Одежда сброшена")
end

-- Основная команда
RegisterCommand("testclothes", function(source, args, rawCommand)
    ped = PlayerPedId()
    currentGender = GetPedGender(ped)
    
    if not args[1] then
        -- Показать категории
        ShowCategories()
    elseif args[1] == "search" then
        -- Поиск
        if args[2] then
            SearchComponentsByName(table.concat(args, " ", 2))
        else
            print("^1Использование: /testclothes search [название]")
        end
    elseif args[1] == "random" then
        -- Случайный наряд
        ApplyRandomOutfit()
    elseif args[1] == "reset" then
        -- Сброс
        ResetClothing()
    elseif args[1] == "gender" then
        -- Смена пола (для тестирования)
        if args[2] == "female" or args[2] == "male" then
            currentGender = args[2]
            print("^2Пол установлен: " .. currentGender)
        else
            print("^1Использование: /testclothes gender [male/female]")
        end
    elseif args[2] then
        -- Применить компонент по категории и номеру
        local category = args[1]
        local index = args[2]
        ApplyComponentByIndex(category, index)
    else
        -- Показать компоненты в категории
        ShowComponentsInCategory(args[1])
    end
end, false)

-- Дополнительная команда для быстрого применения через ApplyShopItemToPed
RegisterCommand("applyclothes", function(source, args, rawCommand)
    ped = PlayerPedId()
    currentGender = GetPedGender(ped)
    
    if not args[1] then
        print("^1Использование: /applyclothes [название_компонента]")
        return
    end
    
    local componentName = table.concat(args, " ")
    print("^2Применение через ApplyShopItemToPed: " .. componentName)
    
    IsPedReadyToRender(ped)
    local componentHash = GetComponentHash(componentName)
    ApplyShopItemToPed(componentHash, ped)
    UpdatePedVariation(ped)
    
    print("^2Компонент применен!")
end, false)

-- Команда для просмотра информации о компоненте
RegisterCommand("clothesinfo", function(source, args, rawCommand)
    ped = PlayerPedId()
    currentGender = GetPedGender(ped)
    
    if not args[1] then
        print("^1Использование: /clothesinfo [категория]")
        return
    end
    
    local category = args[1]
    local componentId = GetComponentIdByCategory(category, currentGender)
    
    if not componentId then
        print("^1Категория не найдена: " .. category)
        return
    end
    
    -- Получаем информацию о текущем компоненте
    local currentDrawable = Citizen.InvokeNative(0xFB4891BD7578CDC1, ped, componentId)
    local maxDrawables = Citizen.InvokeNative(0x8DECB02F88F428BC, ped, componentId, 1)
    
    print("^2=== Информация о компоненте ===")
    print("^3Категория:^7 " .. category)
    print("^3Component ID:^7 0x" .. string.format("%X", componentId))
    print("^3Текущий drawable:^7 " .. currentDrawable)
    print("^3Максимум drawables:^7 " .. maxDrawables)
    print("^3Пол:^7 " .. currentGender)
end, false)

-- Команда для удаления компонента по категории
RegisterCommand("removeclothes", function(source, args, rawCommand)
    ped = PlayerPedId()
    currentGender = GetPedGender(ped)
    
    if not args[1] then
        print("^1Использование: /removeclothes [категория]")
        return
    end
    
    local category = args[1]
    local componentId = GetComponentIdByCategory(category, currentGender)
    
    if not componentId then
        print("^1Категория не найдена: " .. category)
        return
    end
    
    RemoveTagFromMetaPed(ped, componentId)
    UpdatePedVariation(ped)
    print("^2Компонент удален: " .. category)
end, false)

-- ============================================
-- NUI МЕНЮ
-- ============================================

local isMenuOpen = false

-- Открыть меню
local function OpenClothingMenu()
    if isMenuOpen then
        return
    end
    
    ped = PlayerPedId()
    -- Автоматически определяем пол персонажа
    currentGender = GetPedGender(ped)
    
    -- Получаем имя текущего ресурса
    local resourceName = GetCurrentResourceName()
    
    print("^2[Clothing Menu] Открытие меню для пола: " .. currentGender)
    print("^2[Clothing Menu] Имя ресурса: " .. resourceName)
    
    isMenuOpen = true
    SetNuiFocus(true, true)
    
    SendNUIMessage({
        action = 'openMenu',
        gender = currentGender,
        resourceName = resourceName
    })
end

-- Закрыть меню
local function CloseClothingMenu()
    if not isMenuOpen then
        return
    end
    
    isMenuOpen = false
    SetNuiFocus(false, false)
    
    SendNUIMessage({
        action = 'closeMenu'
    })
end

-- Команда для открытия меню
RegisterCommand("clothesmenu", function()
    OpenClothingMenu()
end, false)

-- NUI Callback: Получить категории
RegisterNUICallback('getCategories', function(data, cb)
    -- Определяем пол, если не передан
    local gender = data.gender
    if not gender or gender == "" or gender == nil then
        ped = PlayerPedId()
        gender = GetPedGender(ped)
        currentGender = gender
        print("^2[DEBUG] Пол автоматически определен: " .. gender)
    else
        currentGender = gender
        print("^2[DEBUG] Пол передан из UI: " .. gender)
    end
    
    print("^3[DEBUG] Загрузка категорий для пола: " .. gender)
    
    -- Получаем список категорий
    local categoriesList = GetCategories(gender)
    
    if not categoriesList then
        print("^1[ERROR] Не удалось получить список категорий")
        cb({
            success = false,
            error = "Не удалось получить список категорий",
            categories = {}
        })
        return
    end
    
    print("^3[DEBUG] Найдено категорий: " .. #categoriesList)
    
    local categoriesWithCount = {}
    for _, category in ipairs(categoriesList) do
        if category then
            local components = GetComponentsInCategory(category, gender)
            table.insert(categoriesWithCount, {
                name = category,
                count = #components
            })
        end
    end
    
    print("^3[DEBUG] Отправка " .. #categoriesWithCount .. " категорий в UI")
    
    -- Возвращаем результат
    cb({
        success = true,
        categories = categoriesWithCount
    })
end)

-- NUI Callback: Получить предметы в категории
RegisterNUICallback('getItems', function(data, cb)
    local category = data.category
    local gender = data.gender
    
    -- Определяем пол, если не передан
    if not gender or gender == "" or gender == nil then
        ped = PlayerPedId()
        gender = GetPedGender(ped)
        currentGender = gender
    else
        currentGender = gender
    end
    
    if not category then
        cb({ success = false, items = {}, error = "Категория не указана" })
        return
    end
    
    local items = GetComponentsInCategory(category, gender)
    
    cb({
        success = true,
        items = items
    })
end)

-- NUI Callback: Применить предмет
RegisterNUICallback('applyItem', function(data, cb)
    local category = data.category
    local itemName = data.itemName
    local gender = data.gender
    
    -- Определяем пол, если не передан
    if not gender or gender == "" or gender == nil then
        ped = PlayerPedId()
        gender = GetPedGender(ped)
        currentGender = gender
    else
        currentGender = gender
    end
    
    if not itemName then
        cb({ success = false, error = "Не указано имя предмета" })
        return
    end
    
    ped = PlayerPedId()
    
    local success, params = ApplyComponent(ped, itemName, gender)
    if success then
        PrintComponentParams(params)
        cb({ 
            success = true,
            params = {
                drawableHash = params.drawableHash,
                albedoHash = params.albedoHash,
                normalHash = params.normalHash,
                materialHash = params.materialHash,
                palette = params.palette,
                tint0 = params.tint0,
                tint1 = params.tint1,
                tint2 = params.tint2,
                componentName = params.componentName,
                category = params.category,
                wearableStateHash = params.wearableStateHash,
                shopItemHash = params.shopItemHash
            }
        })
    else
        cb({ success = false, error = "Не удалось применить предмет" })
    end
end)

-- NUI Callback: Закрыть меню
RegisterNUICallback('closeMenu', function(data, cb)
    CloseClothingMenu()
    cb({})
end)

-- Закрытие меню по ESC
CreateThread(function()
    while true do
        Wait(0)
        if isMenuOpen then
            DisableControlAction(0, 1, true) -- LookLeftRight
            DisableControlAction(0, 2, true) -- LookUpDown
            DisableControlAction(0, 24, true) -- Attack
            DisablePlayerFiring(PlayerPedId(), true) -- Disable weapon firing
            DisableControlAction(0, 142, true) -- MeleeAttackAlternate
            DisableControlAction(0, 106, true) -- VehicleMouseControlOverride
        end
    end
end)

-- Инициализация
CreateThread(function()
    Wait(1000)
    print("^2[Clothing Tester] Скрипт загружен!^7")
    print("^3Используйте /clothesmenu для открытия меню^7")
    print("^3Или /testclothes для консольных команд^7")
    print("^3Доступные команды:^7")
    print("^7  /clothesmenu - открыть UI меню")
    print("^7  /testclothes - список категорий")
    print("^7  /testclothes [категория] - список предметов")
    print("^7  /testclothes [категория] [номер] - применить предмет")
    print("^7  /testclothes search [название] - поиск")
    print("^7  /testclothes random - случайный наряд")
    print("^7  /testclothes reset - сбросить одежду")
    print("^7  /applyclothes [название] - быстрое применение")
    print("^7  /removeclothes [категория] - удалить компонент")
    print("^7  /clothesinfo [категория] - информация о компоненте")
end)

