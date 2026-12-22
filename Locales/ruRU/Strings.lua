-- GearSetImprover: ruRU texts added after the first translation (the other
-- ruRU files hold the rest). Keep every %s / %d / %.1f, |cff...|r colour,
-- |T...|t texture and \n exactly as in the English text.

GSI_AddTranslations("ruRU", {
    -- Gear tab radar
    ["Crit immunity"] = "Защита от критов",
    ["Hit chance"] = "Меткость",
    ["Current level"] = "Текущий уровень",
    ["Raid boss"] = "Рейдовый босс",
    ["Hit targets"] = "Порог меткости",
    ["Level"] = "Уровень",
    ["Boss"] = "Босс",
    ["Current hit chance: %.1f%%"] = "Текущая меткость: %.1f%%",
    ["Required hit: %.1f%%"] = "Требуемая меткость: %.1f%%",
    ["Same-level target: %.1f%%"] = "Цель для равного уровня: %.1f%%",
    ["Raid boss cap: %.1f%%"] = "Предел для рейдового босса: %.1f%%",
    ["Required crit immunity: %.1f%%"] = "Требуемая защита от критов: %.1f%%",
    ["Same-level target reached"] = "Цель для равного уровня достигнута",
    ["Same-level target not reached"] = "Цель для равного уровня не достигнута",
    ["The outer edge is the crit immunity threshold."] = "Внешний край — порог иммунитета к критическим ударам.",
    ["The outer edge is the raid boss hit cap."] = "Внешний край — предел меткости для рейдового босса.",
    ["%d upgrades | +%.1f"] = "Улучшений: %d | +%.1f",
    ["Optimized"] = "Оптимально",
    ["Hit chance is unavailable."] = "Меткость недоступна.",
    ["Goal reached"] = "Цель достигнута",
    ["Goal not reached"] = "Цель не достигнута",
    ["Defense-based contribution to critical-hit reduction."] = "Вклад защиты в снижение вероятности критического удара.",
    ["Higher means more value per point; this is not your equipped stat total."] = "Чем выше значение, тем ценнее характеристика; это не количество характеристики на экипировке.",
    ["Hit"] = "Меткость",
})

-- Added 2026-11-30
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Settings.lua
    ["Rating display"] = "Отображение рейтинга",
    -- Features/ItemOverlay.lua
    ["Green"] = "Зелёный",
    ["Gold"] = "Золотой",
    ["Blue"] = "Синий",
    ["Cyan"] = "Бирюзовый",
    ["Purple"] = "Фиолетовый",
    ["White"] = "Белый",
    ["Orange"] = "Оранжевый",
    ["Red"] = "Красный",
    ["Top left"] = "Слева вверху",
    ["Top"] = "Вверху",
    ["Top right"] = "Справа вверху",
    ["Left"] = "Слева",
    ["Center"] = "По центру",
    ["Right"] = "Справа",
    ["Bottom left"] = "Слева внизу",
    ["Bottom"] = "Внизу",
    ["Bottom right"] = "Справа внизу",
    ["RATING IN TOOLTIPS"] = "РЕЙТИНГ В ПОДСКАЗКАХ",
    ["Show GSI scores in item tooltips"] = "Оценки GSI в подсказках предметов",
    ["The score lines of your specs under each item's tooltip, as before."] = "Строки с оценками ваших специализаций под подсказкой каждого предмета, как раньше.",
    ["RATING ON ITEM ICONS"] = "РЕЙТИНГ НА ИКОНКАХ",
    ["Show the rating on item icons"] = "Рейтинг на иконках предметов",
    ["Arrow"] = "Стрелка",
    ["Number shows"] = "Число показывает",
    ["Difference in percent"] = "Разницу в процентах",
    ["The item's own score"] = "Оценку самого предмета",
    ["Only from a difference of (GSI Score)"] = "Только при разнице от (оценка GSI)",
    ["Smaller differences show nothing."] = "При меньшей разнице ничего не показывается.",
    ["Mark worse gear too"] = "Отмечать и худшие предметы",
    ["LOOK"] = "ВИД",
    ["Green and red"] = "Зелёная и красная",
    ["Colour of worse gear"] = "Цвет худших предметов",
    ["Number size"] = "Размер числа",
    ["Shift right"] = "Сдвиг вправо",
    ["Shift up"] = "Сдвиг вверх",
    ["WHERE"] = "ГДЕ",
    ["Bags"] = "Сумки",
    ["Bank"] = "Банк",
    ["Merchant"] = "Торговец",
    ["Loot window"] = "Окно добычи",
    ["Quest rewards"] = "Награды за задания",
    ["The rewards of a quest at its giver, in the quest log and on the map."] = "Награды задания у того, кто его выдаёт, в журнале заданий и на карте.",
    ["Baganator"] = "Baganator",
    ["Baganator places the mark itself (its corner settings); size and colours come from here."] = "Место отметки выбирает сам Baganator (в его настройках углов), размер и цвета берутся отсюда.",
    ["Left click: next, right click: back."] = "Левый щелчок — следующий вариант, правый — предыдущий.",
    ["Reset to defaults"] = "Сбросить настройки",
})

-- Added 2026-11-30
GSI_AddTranslations("ruRU", {
    -- Features/ItemOverlay.lua
    ["EllesmereUI Bags"] = "EllesmereUI Bags",
    ["The bags, reagent bag and bank of EllesmereUI, in grid and list view."] = "Сумки, сумка реагентов и банк EllesmereUI, в виде сетки и списка.",
})

-- Added 2026-11-30
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["Drop"] = "Добыча",
    ["Quest"] = "Задание",
    ["Vendor"] = "Торговец",
    ["Crafted"] = "Ремесло",
    ["Reputation"] = "Репутация",
    ["PvP"] = "PvP",
    ["Gear you can get in WoW Forever that beats what you wear, scored for your spec, and where it comes from."] = "Предметы, которые можно получить в WoW Forever и которые лучше надетого, с оценкой для вашей специализации и тем, где их взять.",
    ["Where it comes from"] = "Где взять",
    ["Required level"] = "Требуемый уровень",
    ["Hide raids not open yet"] = "Скрыть ещё не открытые рейды",
    ["Its raid opens on %s."] = "Его рейд откроется %s.",
    ["Shift-click: link in chat, Ctrl-click: try on."] = "Shift+щелчок — ссылка в чат, Ctrl+щелчок — примерить.",
    ["The item catalog is not loaded: restart the game client after updating GearSetImprover."] = "Каталог предметов не загружен: перезапустите клиент игры после обновления GearSetImprover.",
    ["%s: %d items for you in WoW Forever, %d better than what you wear among the best %d."] = "%s: для вас в WoW Forever %d предметов, лучше надетого — %d из лучших %d.",
    ["Loading %d items..."] = "Загрузка предметов: %d...",
    ["World drop or unknown source"] = "Мировая добыча или источник неизвестен",
    ["Level %d"] = "%d-й ур.",
    ["from %s"] = "с %s",
})

-- Added 2026-11-30
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["Rings"] = "Кольца",
    ["Trinkets"] = "Аксессуары",
    ["Ranged"] = "Дальний бой",
    ["All sources"] = "Все источники",
    ["World drop"] = "Мировая добыча",
    ["No sources"] = "Источники не выбраны",
    ["Sources: %d of %d"] = "Источники: %d из %d",
    ["Up to my level"] = "До моего уровня",
    ["Up to 5 levels above"] = "До +5 уровней",
    ["Any level"] = "Любой уровень",
    ["Alchemy"] = "Алхимия",
    ["Blacksmithing"] = "Кузнечное дело",
    ["Enchanting"] = "Наложение чар",
    ["Engineering"] = "Инженерное дело",
    ["Leatherworking"] = "Кожевничество",
    ["Mining"] = "Горное дело",
    ["Skinning"] = "Снятие шкур",
    ["Tailoring"] = "Портняжное дело",
    ["Crafting"] = "Ремесло",
})

-- Added 2026-12-01
GSI_AddTranslations("ruRU", {
    -- UI/UI_Shared.lua
    ["|cff00ff00[GearSetImprover]|r |cffff8800In combat: the window will open or close when combat ends.|r"] = "|cff00ff00[GearSetImprover]|r |cffff8800В бою: окно откроется или закроется, когда бой закончится.|r",
})

-- Added 2026-12-07
GSI_AddTranslations("ruRU", {
    -- UI/UI.lua
    ["Worn gear and bags"] = "Надетое и сумки",
    ["Gear to get"] = "Что добыть",
    ["Where to find better"] = "Где взять лучше",
    ["What stats are worth"] = "Цена характеристик",
    ["Sets and bar buttons"] = "Комплекты и кнопки",
    ["Sell or disenchant"] = "Продать или распылить",
    ["Help"] = "Справка",
    -- UI/UI_Tab_Gear.lua
    ["Check again"] = "Проверить заново",
    ["Checking..."] = "Проверяю...",
    ["Checking your bags..."] = "Проверяю сумки...",
    ["Save as set"] = "Сохранить комплект",
    ["Worn"] = "Надето",
    ["Better in your bags"] = "Лучше в сумках",
    ["Better gear in your bags: %d. Together: +%.1f score."] = "В сумках есть вещи лучше надетых: %d. Вместе: +%.1f к оценке.",
    ["You wear the best gear you have."] = "На вас лучшее из того, что есть.",
    -- UI/UI_Tab_Weights.lua
    ["Really delete?"] = "Точно удалить?",
    ["Show all stats"] = "Показать все характеристики",
    ["What one point of each stat is worth to this spec. Your changes count after Save."] = "Сколько стоит единица каждой характеристики для этой специализации. Изменения действуют после «Сохранить».",
    ["Stat weights: %s, %s"] = "Веса характеристик: %s, %s",
    -- UI/UI_SpecCards.lua
    ["Wear set"] = "Надеть комплект",
    ["Show in item tooltips:"] = "Показывать в подсказках предметов:",
    ["Playing now"] = "Играете сейчас",
    ["Worn now"] = "Сейчас надет",
    -- Features/SpecSets.lua
    ["|cffffcc00[GearSetImprover]|r No Equipment Set for |cff00ff00%s|r yet: GSI saves one when it equips gear for the spec (/gsi equip), or choose sets on the Macros & Sets tab."] = "|cffffcc00[GearSetImprover]|r Для |cff00ff00%s|r пока нет комплекта экипировки: GSI сохраняет его, когда надевает экипировку для специализации (/gsi equip), или выберите комплекты на вкладке «Макросы и комплекты».",
    -- UI/UI_Tab_Macros.lua
    ["Equip best gear"] = "Надеть лучшее",
    ["Does now what the macro does: puts on the best gear you have for this spec and mode and saves it as an Equipment Set."] = "Делает сейчас то же, что макрос: надевает лучшее из того, что у вас есть, для этой специализации и режима и сохраняет как комплект экипировки.",
    ["Writes this macro again with GSI's command and icon."] = "Записывает этот макрос заново с командой и значком GSI.",
    ["Makes this macro. Then click or drag its icon to put it on your action bar."] = "Создаёт этот макрос. Затем щёлкните по его значку или перетащите его, чтобы поставить на панель команд.",
    ["Created (this character)"] = "Создан (этот персонаж)",
    ["Created (all characters)"] = "Создан (все персонажи)",
    ["Not created yet"] = "Ещё не создан",
    ["%d of %d macros created."] = "Создано макросов: %d из %d.",
    ["Macro slots in use: %d of %d for this character, %d of %d for all your characters."] = "Занято ячеек макросов: %d из %d у этого персонажа, %d из %d общих.",
    ["Makes every macro of this page that is missing and updates the others."] = "Создаёт все недостающие макросы этой страницы и обновляет остальные.",
    ["Take disenchant macro"] = "Взять макрос распыления",
    ["Macros"] = "Макросы",
    ["A macro is a button for your action bar. One press puts on the best gear you have for its spec and mode and saves it as a set."] = "Макрос: кнопка для панели команд. Одно нажатие надевает лучшее из того, что у вас есть, для его специализации и режима и сохраняет это как комплект.",
    ["Sets"] = "Комплекты",
    ["A spec's set is saved gear that goes on when you switch to that spec. With several sets, GSI asks which one."] = "Комплект специализации: сохранённая экипировка, которая надевается при переходе на эту специализацию. Если комплектов несколько, GSI спросит, какой надеть.",
    ["  |cff00ff00/gsi gear|r - Open 'Gear'"] = "  |cff00ff00/gsi gear|r - открыть «Экипировка»",
    ["  |cff00ff00/gsi get|r - Open 'Gear to get'"] = "  |cff00ff00/gsi get|r - открыть «Что добыть»",
    ["  |cff00ff00/gsi macros|r - Open 'Macros & Sets'"] = "  |cff00ff00/gsi macros|r - открыть «Макросы и комплекты»",
    -- Features/JunkTab.lua
    ["|cff888888No vendor price|r"] = "|cff888888Нет цены у торговца|r",
    ["Locked items"] = "Закреплённые предметы",
    ["Filters"] = "Фильтры",
    ["Locked items (%d)"] = "Закреплённые (%d)",
    ["Gear in your bags that is worse than what you wear and is in no equipment set. Gray junk is not touched."] = "Экипировка в сумках, которая хуже надетой и не входит ни в один комплект. Серый хлам не трогается.",
    ["Disenchant next (%d)"] = "Распылить следующий (%d)",
    ["|cff888888Tip: the tab 'Macros & Sets' of the GSI window has this as a macro for your action bar.|r"] = "|cff888888Совет: на вкладке «Макросы и комплекты» окна GSI это есть в виде макроса для панели команд.|r",
    ["List gear that is worse by at least %d score"] = "Хуже надетого минимум на %d ед. оценки",
    ["Include armor lighter than your class's main type"] = "Включая броню легче основной для класса",
    ["Why it is listed"] = "Почему в списке",
    ["No old gear in your bags."] = "Старой экипировки в сумках нет.",
    ["Old gear in your bags: %d. Sell it to the merchant."] = "Старой экипировки в сумках: %d. Продайте её торговцу.",
    ["Old gear in your bags: %d. Disenchant it, or sell it at a merchant."] = "Старой экипировки в сумках: %d. Распылите её или продайте торговцу.",
    ["Old gear in your bags: %d. Open a merchant to sell it."] = "Старой экипировки в сумках: %d. Чтобы продать, откройте торговца.",
    ["You cannot use it"] = "Вам не подходит",
    ["Lighter armor type"] = "Более лёгкая броня",
    ["Score %.0f, worse by %.0f"] = "Оценка %.0f, хуже на %.0f",
    ["At a merchant"] = "У торговца",
    -- UI/UI_Modals.lua
    ["1. Your spec and what you gear for"] = "1. Специализация и цель",
    ["GearSetImprover gives every item a score for your spec, with stat weights made for WoW Forever. A higher score is better.\n\n"] = "GearSetImprover ставит каждой вещи оценку для вашей специализации по весам характеристик, рассчитанным для WoW Forever. Чем выше оценка, тем лучше вещь.\n\n",
    ["At the top of the window choose your |cffffcc00spec|r and what you gear for: one target or many, and for a tank survival or threat.\n\n"] = "Вверху окна выберите |cffffcc00специализацию|r и то, под что одеваетесь: одна цель или много, а для танка выживание или угроза.\n\n",
    ["Every number in the window follows that choice."] = "Все числа в окне считаются под этот выбор.",
    ["2. Gear: what you wear and what is better"] = "2. Экипировка: что надето и что лучше",
    ["• |cffffcc00Save as set|r stores what you wear as the equipment set of this spec."] = "• |cffffcc00Сохранить комплект|r запоминает надетое как комплект экипировки этой специализации.",
    ["3. Gear to get, and Clean-up"] = "3. Что добыть и очистка",
    ["|cffffcc00Gear to get|r shows, slot by slot, items better than yours and where they come from: drops, quests, vendors, crafting, reputation.\n\n"] = "|cffffcc00«Что добыть»|r показывает по ячейкам вещи лучше ваших и откуда они: добыча, задания, торговцы, ремёсла, репутация.\n\n",
    ["|cffffcc00Clean-up|r lists gear in your bags that is worse than what you wear, to sell or disenchant.\n"] = "|cffffcc00«Очистка»|r показывает экипировку в сумках, которая хуже надетой: её можно продать или распылить.\n",
    ["• Gray junk is not touched, and items of your equipment sets are never listed.\n"] = "• Серый хлам не трогается, а вещи из ваших комплектов экипировки в список не попадают.\n",
    ["• Lock an item in that list and it will not be offered again."] = "• Закрепите вещь в этом списке, и она больше не будет предлагаться.",
    ["4. Stat weights, macros and settings"] = "4. Веса, макросы и настройки",
    ["• |cffffcc00Stat Weights|r: what each stat is worth for your spec. Change the numbers, or import a Pawn string.\n"] = "• |cffffcc00Веса характеристик|r: сколько стоит каждая характеристика для вашей специализации. Меняйте числа или импортируйте строку Pawn.\n",
    ["• |cffffcc00Macros & Sets|r: buttons for your action bars that put a set on, and the sets of each spec.\n"] = "• |cffffcc00Макросы и комплекты|r: кнопки для панелей команд, которые надевают комплект, и комплекты каждой специализации.\n",
    ["The |cffffcc00Help|r button at the bottom left opens this guide again."] = "Кнопка |cffffcc00Справка|r внизу слева открывает это руководство снова.",
})

-- Added 2026-12-07
GSI_AddTranslations("ruRU", {
    -- UI/UI_Style.lua
    ["Flat"] = "Плоский",
    ["GSI's own look: flat panels, switches, your class colour."] = "Собственный вид GSI: плоские панели, переключатели, цвет вашего класса.",
    ["Blizzard"] = "Blizzard",
    ["The game's look: its buttons, check boxes and borders."] = "Вид игры: её кнопки, флажки и рамки.",
    ["How GSI's windows look. A change shows after the interface reloads."] = "Как выглядят окна GSI. Изменение видно после перезагрузки интерфейса.",
    ["In use"] = "Используется",
    ["Use this look"] = "Выбрать этот вид",
    ["Reload the interface to see the chosen look."] = "Перезагрузите интерфейс, чтобы увидеть выбранный вид.",
    ["Reload UI"] = "Перезагрузить интерфейс",
    ["After reload"] = "После перезагрузки",
    -- UI/UI.lua
    ["Options and look"] = "Параметры и вид",
    -- Features/SpecSets.lua
    ["|cffffcc00[GearSetImprover]|r Both talent groups use the tree of %s: choose its group on the spec's card (Macros & Sets). Staying in group %d."] = "|cffffcc00[GearSetImprover]|r Обе группы талантов используют ветку %s: выберите её группу на карточке специализации (Макросы и комплекты). Остаёмся в группе %d.",
    -- UI/UI_Modals.lua
    ["• |cffffcc00Settings|r: every switch of the addon, and the look of its windows.\n\n"] = "• |cffffcc00Настройки|r: все переключатели аддона и вид его окон.\n\n",
    -- UI/UI_Tab_Settings.lua
    ["What the list shows (how much worse, lighter armor, white gear, gear you cannot use) is set under Filters on the Clean-up tab."] = "Что показывает список (насколько хуже, более лёгкая броня, белые вещи, вещи, которые вы не можете носить), задаётся в «Фильтрах» на вкладке «Очистка».",
    ["Window look"] = "Вид окна",
})

-- Added 2026-12-07
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Settings.lua
    ["Effects that help the whole raid, such as lowering the target's armor or making it take more spell damage, count in the score. Bonuses against one kind of foe (Undead, Demons, Dragonkin) never count."] = "Эффекты, которые помогают всему рейду, например снижение брони цели или повышение урона, который она получает от заклинаний, учитываются в оценке. Бонусы против одного типа противников (нежить, демоны, драконы) не учитываются никогда.",
})

-- Gear tab laid out as the character window (UI/UI_Tab_Gear.lua) and its page of the guide
GSI_AddTranslations("ruRU", {
    ["Shirt"] = "Рубашка",
    ["Tabard"] = "Гербовая накидка",
    ["Click to see this slot on the right."] = "Щелчок — показать ячейку справа.",
    ["Better"] = "Лучше",
    ["Nothing better in your bags or bank."] = "В сумках и банке нет ничего лучше.",
    ["Click a slot to see it here."] = "Щёлкните ячейку, чтобы увидеть её здесь.",
    ["and %d more"] = "и ещё %d",
    ["The |cffffcc00Gear|r tab shows what you wear the way the character window does. A green arrow marks a slot with something better in your bags or bank; the number under the slot's score is what it adds.\n\n"] = "Вкладка |cffffcc00«Экипировка»|r показывает надетое так же, как окно персонажа. Зелёная стрелка отмечает ячейку, для которой в сумках или банке есть вещь лучше; число под оценкой ячейки — сколько она добавит.\n\n",
    ["• Click a slot: the panel on the right shows what you wear there and what is better, with |cffffcc00Equip|r. |cffffcc00Equip All|r puts on everything that is better.\n"] = "• Щёлкните ячейку: панель справа покажет, что на ней надето и что лучше, с кнопкой |cffffcc00«Надеть»|r. |cffffcc00«Надеть всё»|r надевает всё, что лучше.\n",
    ["• Tick |cffffcc00Lock|r for a slot to keep what you wear there: the addon will not replace it.\n"] = "• Отметьте |cffffcc00«Закрепить»|r у ячейки, чтобы оставить надетое: аддон не будет его заменять.\n",
})

-- The Gear tab's layout (Settings > General), the list layout's headings and its line in the 2.0.0 notes
GSI_AddTranslations("ruRU", {
    ["Gear tab layout"] = "Вид вкладки «Экипировка»",
    ["Character window"] = "Окно персонажа",
    ["List"] = "Список",
    ["Slot"] = "Ячейка",
    ["Score"] = "Оценка",
    ["|cff00ff00New:|r Gear tab layout under Settings > General shows Gear as a list instead: a row per slot, with Equip and Lock in the row."] = "|cff00ff00Новое:|r в «Настройки» > «Общее» вкладку «Экипировка» можно показать списком: строка на ячейку, с «Надеть» и «Закрепить» в строке.",
})

-- Added 2026-12-12
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Gear.lua
    ["Locked for current build"] = "Закреплено для текущего набора",
    ["Click to lock this slot for all builds."] = "Нажмите, чтобы закрепить этот слот во всех наборах.",
    ["Locked for all builds"] = "Закреплено во всех наборах",
    ["Click to unlock this slot."] = "Нажмите, чтобы снять закрепление слота.",
    ["Free"] = "Не закреплено",
    ["Click to lock this slot for the current build."] = "Нажмите, чтобы закрепить этот слот для текущего набора.",
    ["Upgrade"] = "Улучшение",
    ["Available bag items"] = "Доступные предметы в сумках",
    ["Loading bag items..."] = "Загрузка предметов из сумок...",
    ["No items available for this slot in your bags."] = "В сумках нет предметов для этого слота.",
})

-- Added 2026-12-14
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["Several bosses"] = "Несколько боссов",
    ["Trash mobs"] = "Рядовые противники",
})

-- Added 2026-12-15
GSI_AddTranslations("ruRU", {
    -- Features/TooltipHook.lua
    ["%.1f damage per second"] = "%.1f урона в секунду",
    ["%.1f healing per second"] = "%.1f исцеления в секунду",
    ["%.1f absorbed per second"] = "%.1f поглощения в секунду",
    ["%.1f mana per second"] = "%.1f маны в секунду",
    ["%.1f rage per second"] = "%.1f ярости в секунду",
    ["%.1f energy per second"] = "%.1f энергии в секунду",
    ["%.1f extra attacks per minute"] = "%.1f доп. атак в минуту",
    ["wowsims sim"] = "сим wowsims",
    ["stats up %d%% of the time"] = "характеристики действуют %d%% времени",
})

-- Added 2026-12-15
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Settings.lua
    ["How GSI shows whether an item is better than what you wear: numbers in tooltips, and on item icons a glow, chevrons, arrows or a number. The sample icons show the current look."] = "Как GSI показывает, лучше ли предмет надетого: числами в подсказках, а на иконках — свечением, шевронами, стрелками или числом. Образцы иконок показывают текущий вид.",
    -- Features/ItemOverlay.lua
    ["On the icon of gear that is better than what you wear: a glow, chevrons or arrows, and a number if you like."] = "На иконке предмета, который лучше надетого: свечение, шевроны или стрелки и, по желанию, число.",
    ["Mark"] = "Отметка",
    ["Glow around the icon"] = "Свечение вокруг иконки",
    ["Chevrons"] = "Шевроны",
    ["Arrows"] = "Стрелки",
    ["No mark, the number only"] = "Без отметки, только число",
    ["No number"] = "Без числа",
    ["Difference in GSI score"] = "Разницу в оценке GSI",
    ["A mark or a negative number on gear worse than what you wear."] = "Отметка или отрицательное число на предметах хуже надетого.",
    ["UPGRADE SIZES"] = "РАЗМЕР УЛУЧШЕНИЯ",
    ["Tell small, medium and big upgrades apart"] = "Различать малые, средние и большие улучшения",
    ["By the difference in percent of what you wear: each size its own colour, a stronger glow and more chevrons or arrows. Gear for an empty slot is a big upgrade."] = "По разнице в процентах от надетого: у каждого размера свой цвет, свечение сильнее, шевронов или стрелок больше. Вещь для пустого слота — большое улучшение.",
    ["Medium upgrade from (%)"] = "Среднее улучшение от (%)",
    ["Big upgrade from (%)"] = "Большое улучшение от (%)",
    ["Colour of small upgrades"] = "Цвет малых улучшений",
    ["Colour of medium upgrades"] = "Цвет средних улучшений",
    ["Colour of big upgrades"] = "Цвет больших улучшений",
    ["Big upgrades pulse"] = "Большие улучшения пульсируют",
    ["The glow of a big upgrade brightens and fades."] = "Свечение большого улучшения то разгорается, то гаснет.",
    ["In the colours above"] = "Цветами выше",
    ["Size of chevrons and arrows"] = "Размер шевронов и стрелок",
    ["Place of chevrons and arrows"] = "Место шевронов и стрелок",
    ["Place of the number"] = "Место числа",
    -- UI/UI_Tab_Recs.lua
    ["Wish list"] = "Список желаний",
    ["Search in Auctionator"] = "Искать в Auctionator",
    ["Searches the items of your wish list that can be bought, in Auctionator's Shopping tab."] = "Ищет на вкладке Shopping в Auctionator вещи из списка желаний, которые можно купить.",
    ["Open the auction house, with Auctionator loaded."] = "Откройте аукцион; нужен аддон Auctionator.",
    ["Show the wish list on screen"] = "Показывать список желаний на экране",
    ["%s is yours already: in your bags, your bank or worn."] = "%s уже у вас: в сумках, в банке или надето.",
    ["Take it off the wish list"] = "Убрать из списка желаний",
    ["Add to the wish list"] = "Добавить в список желаний",
    ["The wish list stays on screen until you have the item, and the item glows in the loot window when it drops."] = "Список желаний остаётся на экране, пока вещь не окажется у вас, а когда она выпадет, она засветится в окне добычи.",
    ["Your wish list is empty: click the star of an item in a slot's list to add it."] = "Список желаний пуст: нажмите звёздочку у вещи в списке слота, чтобы добавить её.",
    ["Wish list: %d items, %d better than what you wear. They stay on screen until you have them."] = "Список желаний: %d шт., лучше надетого — %d. Они остаются на экране, пока не окажутся у вас.",
    -- UI/UI_Tab_Macros.lua
    ["  |cff00ff00/gsi wish|r - Show or hide your wish list on screen"] = "  |cff00ff00/gsi wish|r - Показать или скрыть список желаний на экране",
    -- Features/WishList.lua
    ["Wish list: %s is yours!"] = "Список желаний: %s у вас!",
    ["Searching the auction house needs the Auctionator addon."] = "Для поиска на аукционе нужен аддон Auctionator.",
    ["Open the auction house first."] = "Сначала откройте аукцион.",
    ["Nothing on your wish list can be bought: every item binds when picked up."] = "В списке желаний нечего покупать: все вещи становятся персональными при получении.",
    ["Right-click: take it off the wish list. Shift-click: link in chat."] = "Правый щелчок — убрать из списка желаний. Shift+щелчок — ссылка в чат.",
    ["Hide the wish list"] = "Скрыть список желаний",
    ["/gsi wish shows it again, or the box in Gear to get."] = "Вернуть: /gsi wish или галочка во вкладке «Что добыть».",
    ["Wish list (%d)"] = "Список желаний (%d)",
    ["and %d more in Gear to get"] = "и ещё %d во вкладке «Что добыть»",
    ["Wish list: %s dropped!"] = "Список желаний: выпало %s!",
    ["Your wish list is empty: click the star of an item in Gear to get to add it."] = "Список желаний пуст: нажмите звёздочку у вещи во вкладке «Что добыть», чтобы добавить её.",
})

-- Added 2026-12-15
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["Best set"] = "Лучший комплект",
    ["wowsims"] = "wowsims",
    ["Export to wowsims"] = "Экспорт в wowsims",
    ["The best set as wowsims' JSON, to copy and paste in wowsims under Import > JSON."] = "Лучший комплект в формате JSON для wowsims: скопируйте и вставьте в wowsims через Import > JSON.",
    ["Put the set on the wish list"] = "Добавить комплект в список желаний",
    ["Every item of the best set that you do not have yet goes on your wish list."] = "Все вещи лучшего комплекта, которых у вас ещё нет, попадут в список желаний.",
    ["Plan again"] = "Подобрать заново",
    ["The set is planned anew from the gear you wear and the sources ticked."] = "Комплект подбирается заново из надетых вещей и отмеченных источников.",
    ["Unlock the slot"] = "Открепить слот",
    ["Lock the slot"] = "Закрепить слот",
    ["A locked slot keeps this item, and the rest of the set is planned around it."] = "Закреплённый слот сохраняет эту вещь, а остальной комплект подбирается под неё.",
    ["You wear it"] = "Надето на вас",
    ["Planning the best set..."] = "Подбираю лучший комплект...",
    ["Planning the best set: loading items, %d of %d..."] = "Подбираю лучший комплект: загрузка вещей, %d из %d...",
    ["Planning the best set: scoring items, %d of %d..."] = "Подбираю лучший комплект: оценка вещей, %d из %d...",
    ["Planning the best set: trying the combinations..."] = "Подбираю лучший комплект: перебор сочетаний...",
    ["Best set: %.1f, %+.1f over what you wear (%+.0f%%). From gear: hit %.1f%%, crit %.1f%%."] = "Лучший комплект: %.1f, %+.1f к надетому (%+.0f%%). С экипировки: меткость %.1f%%, крит %.1f%%.",
    ["Defense +%d."] = "Защита +%d.",
    ["The best set could not be planned."] = "Не удалось подобрать лучший комплект.",
    ["The two-hand weapon takes both hands"] = "Двуручное оружие занимает обе руки",
    ["No item for this slot"] = "Нет вещи для этого слота",
    ["%d items of the best set are on your wish list now."] = "Вещей лучшего комплекта добавлено в список желаний: %d.",
    ["Ctrl+C copies it. In wowsims: Import, then JSON."] = "Ctrl+C — скопировать. В wowsims: Import, затем JSON.",
    ["The best set is not planned yet."] = "Лучший комплект ещё не подобран.",
})

-- Added 2026-12-15
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["Enchants"] = "Чары",
    ["Enchanting trainer (%s)"] = "Учитель наложения чар (%s)",
    ["Enchanting trainer"] = "Учитель наложения чар",
    ["On the item now"] = "Сейчас на вещи",
    ["Nothing"] = "Ничего",
    ["%+.1f to the item's score"] = "%+.1f к оценке вещи",
    ["Auction house"] = "Аукцион",
    ["Reagents"] = "Реагенты",
    ["Total"] = "Итого",
    ["Reagents sold only at the auction house get a price with Auctionator, once it has scanned."] = "Реагенты, которые продаются только на аукционе, получают цену с Auctionator после его сканирования.",
    ["A ? is a reagent Auctionator has no price for yet: scan the auction house with it."] = "? — реагент, для которого у Auctionator ещё нет цены: просканируйте им аукцион.",
    ["Where the formula comes from"] = "Откуда формула",
    ["Also good"] = "Тоже хорошо",
    ["The enchantment data is not loaded: restart the game client after updating GearSetImprover."] = "Данные о чарах не загружены: перезапустите клиент игры после обновления GearSetImprover.",
    ["Enchantment #%d"] = "Чары #%d",
    ["On it already"] = "Уже наложены",
    ["Enchantments: %d of your %d items that take one can get a better one."] = "Чары: %d из %d ваших вещей, на которые накладываются чары, можно улучшить.",
    ["Reagents at the price Auctionator last saw."] = "Реагенты по последней цене из Auctionator.",
    ["Without Auctionator only the reagents vendors sell have a price."] = "Без Auctionator цена есть только у реагентов, которые продают торговцы.",

    -- Customizations: Sell skip DE & Tooltip Order
    ["Skip disenchantable items when selling"] = "Пропускать распыляемые предметы при продаже",
    ["When selling all at a merchant, skip items that should be disenchanted instead. Hold Shift to sell all items anyway."] = "При продаже торговцу пропускает предметы для распыления. Удерживайте Shift, чтобы продать всё.",
    ["|cffffcc00GSI:|r 0 item(s) sold (%d kept for disenchanting). Hold Shift to sell all."] = "|cffffcc00GSI:|r 0 предмет(ов) продано (%d оставлено для распыления). Удерживайте Shift, чтобы продать всё.",
    ["|cffffcc00GSI:|r %d item(s) sold to merchant (%d kept for disenchanting)."] = "|cffffcc00GSI:|r %d предмет(ов) продано торговцу (%d оставлено для распыления).",
    ["Tooltip Order"] = "Порядок в подсказке",
    ["Arrange the order in which spec values appear in item tooltips."] = "Настройте порядок отображения значений специализаций в подсказках предметов.",
    ["Auto (active spec first)"] = "Авто (активная специализация первой)",

    -- Gear to get: level range and stat goal (UI/UI_Tab_Recs.lua)
    ["Battlegrounds: %d"] = "Поля боя: %d",
    ["Battlegrounds: %d-%d"] = "Поля боя: %d-%d",
    ["Levels %d-%d"] = "Уровни %d-%d",
    ["Level range: from"] = "Диапазон уровней: от",
    ["Level range: to"] = "Диапазон уровней: до",
    ["The gear is picked and scored for a character of the second level: what to have when you get there. Gear for levels under the first one is listed only where it beats the gear of the range. Empty a box to go back to your own level."] = "Вещи подбираются и оцениваются для персонажа второго уровня: что надеть, когда вы до него дойдёте. Вещи для уровней ниже первого показаны, только если они лучше вещей диапазона. Очистите поле, чтобы вернуться к своему уровню.",
    ["Enter takes what you typed."] = "Enter принимает введённое.",
    ["%s: %d items for levels %d-%d, %d better than what you wear, scored for level %d."] = "%s: %d вещей для уровней %d-%d, %d лучше надетого, оценка для %d-го уровня.",
    ["No stat goal"] = "Без цели по характеристике",
    ["Stat goal"] = "Цель по характеристике",
    ["Stat goal: how much"] = "Цель по характеристике: сколько",
    ["What brings you closer to the goal comes first, then what scores more. The best set reaches the goal first and gives up as little score for it as it can. Defense and hit count with what you have without gear, the other stats from gear alone."] = "Сначала идёт то, что приближает к цели, затем то, что даёт больше оценки. Лучший комплект сначала достигает цели и отдаёт за неё как можно меньше оценки. Защита и меткость считаются вместе с тем, что у вас есть без вещей, остальные характеристики только с вещей.",
    ["Worn: %s of %s"] = "Надето: %s из %s",
    ["In the set: %s of %s"] = "В комплекте: %s из %s",
    ["In the set: %s of %s, the most found"] = "В комплекте: %s из %s, больше не нашлось",
})

-- Added 2026-12-18
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["Raids"] = "Рейды",
    ["Dungeons"] = "Подземелья",
    ["Open world"] = "Открытый мир",
    ["Best enchantments"] = "Лучший набор чар",
    ["For each item the enchantment that adds the most, whatever it costs."] = "Для каждой вещи — чары, которые дают больше всего, сколько бы они ни стоили.",
    ["Cheaper enchantments"] = "Набор чар дешевле",
    ["For each item the enchantment that saves the most for what it gives up, with at least half of the best one's gain. Where nothing cheaper is worth it, the best one stays."] = "Для каждой вещи — чары, которые экономят больше всего за то, что теряется, и дают не меньше половины прироста лучших. Где ничего дешевле не выгодно, остаются лучшие.",
    ["%s trainer (%s)"] = "%s: учитель (%s)",
    ["%s trainer"] = "%s: учитель",
    ["The quest asks for"] = "Задание просит",
    ["The best one"] = "Лучшие",
    ["Cheaper"] = "Дешевле",
    ["%+.1f for %s"] = "%+.1f за %s",
    ["Saves %s, %.1f weaker than the best"] = "Дешевле на %s, слабее лучших на %.1f",
    ["per use"] = "за раз",
    ["Temporary"] = "временные",
    ["Cheaper enchantments for %d of %d items, the best ones for the rest."] = "Чары дешевле — для %d из %d вещей, для остальных — лучшие.",
    ["Nothing cheaper is worth it: these are the best enchantments."] = "Дешевле ничего выгодного нет: это лучшие чары.",
    ["Choosing cheaper enchantments needs prices: load Auctionator and scan the auction house with it."] = "Чтобы подобрать чары дешевле, нужны цены: включите Auctionator и просканируйте им аукцион.",
})

-- Added 2026-12-18
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Settings.lua
    ["OTHER PLAYERS"] = "ДРУГИЕ ИГРОКИ",
    ["Score other players' gear on mouseover"] = "Оценивать экипировку других игроков при наведении",
    ["Hovering another player adds the score of the gear they wear to their tooltip, for the spec their talents play. GSI asks the game for their gear as the inspect window does, without opening it: not in combat, not while the inspect window is open, only for players close enough to inspect, and at most once every 2 seconds. A score is kept for 5 minutes."] = "При наведении на другого игрока в его подсказку добавляется оценка надетой на нём экипировки для специализации, которую дают его таланты. GSI запрашивает его экипировку у игры так же, как окно осмотра, но не открывая его: не в бою, не пока открыто окно осмотра, только для игроков в пределах дальности осмотра и не чаще раза в 2 секунды. Оценка хранится 5 минут.",
    -- Features/InspectScore.lua
    ["talents unknown"] = "таланты неизвестны",
    ["no answer"] = "нет ответа",
    ["inspecting..."] = "осмотр...",
})

-- Added 2026-12-18
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Settings.lua
    ["Text size"] = "Размер текста",
    ["The size of the text in GSI's window, the Clean-up list, the upgrade toasts and the set chooser, for all your characters. Item tooltips keep the game's size; the ratings on items in bags have their own under Rating display."] = "Размер текста в окне GSI, списке очистки, уведомлениях об улучшениях и выборе комплекта, один для всех ваших персонажей. Подсказки к предметам сохраняют размер игры, а у рейтинга на предметах в сумках свой размер в разделе «Отображение рейтинга».",
})

-- Added 2026-12-18
GSI_AddTranslations("ruRU", {
    -- UI/UI_Modals.lua
    ["From 90 to 140%, in Settings > General > Window"] = "От 90 до 140%, в Настройки > Общее > Окно",
    ["Resizable window"] = "Окно меняет размер",
    ["Drag its corner; one size and place for all characters"] = "Тяните за угол; размер и место общие для всех персонажей",
    ["Levels and goals"] = "Уровни и цели",
    ["Gear for levels such as 10-19, or for 440 defense"] = "Вещи на уровни, например 10-19, или на 440 защиты",
    ["Best set and wish list"] = "Лучший комплект и список желаний",
    ["The whole set to get; a star puts an item on the list"] = "Весь комплект на вынос; звёздочка кладёт вещь в список",
    ["Where to get it"] = "Где добыть",
    ["Each item's source and boss, the new raids included"] = "Источник и босс каждой вещи, включая новые рейды",
    ["Simmed weights"] = "Веса из симуляций",
    ["Stats, trinkets, sets and enchants from fresh sims"] = "Статы, аксессуары, сеты и чары по свежим симуляциям",
    ["Ratings on icons"] = "Рейтинг на иконках",
    ["A glow in your bags, BetterBags and loot rolls"] = "Подсветка в сумках, BetterBags и при розыгрыше добычи",
    ["Lighter armor"] = "Более лёгкая броня",
    ["Offered too when its stats are better"] = "Предлагается и она, если по статам лучше",
    ["The main changes since 2.0."] = "Главное с версии 2.0.",
})

-- Added 2026-12-18
GSI_AddTranslations("ruRU", {
    -- UI/UI_Modals.lua
    ["Other players' gear"] = "Экипировка других игроков",
    ["Hover over a player to score their gear for their spec"] = "Наведите на игрока, и GSI оценит его вещи под его спек",
})

-- Added 2026-12-19
GSI_AddTranslations("ruRU", {
    -- UI/UI_SpecCards.lua
    ["Auto: the %s set"] = "Авто: комплект «%s»",
    ["None: the gear stays"] = "Нет: экипировка не меняется",
    ["Druid forms"] = "Облики друида",
    ["The set %s puts on"] = "%s: какой комплект надевать",
    ["Auto: the %s set for the weights it is scored with now, else its first set. None: this form leaves your gear as it is. Or pick any of your sets."] = "Авто: комплект специализации «%s» для весов, по которым она сейчас оценивается, иначе её первый комплект. Нет: в этом облике экипировка не меняется. Или выберите любой из своих комплектов.",
    ["On: shifting into a form puts on its set, after combat if you are fighting."] = "Включено: при смене облика надевается его комплект, в бою — после боя.",
    ["Off: turn it on in Settings > General, under Spec and gear."] = "Выключено: включите в Настройки > Общее, раздел «Специализация и экипировка».",
    ["In this form now"] = "Сейчас в этом облике",
    ["Auto: no set yet"] = "Авто: комплекта пока нет",
    -- Features/SpecSets.lua
    ["Cat Form"] = "Облик кошки",
    ["Bear Form"] = "Облик медведя",
    ["Moonkin Form"] = "Облик лунного совуха",
    -- UI/UI_Tab_Settings.lua
    ["Shifting into Cat, Bear or Moonkin Form puts on its set"] = "Облик кошки, медведя или лунного совуха надевает свой комплект",
    ["The form's set goes on as you shift, after combat if you are fighting. Choose each form's set at the bottom of the Sets page on Macros & Sets; Auto takes the set of the form's spec (Feral Cat, Feral Bear, Balance). Caster, travel and aquatic form change nothing."] = "Комплект облика надевается, когда вы принимаете облик, в бою — после боя. Комплект каждого облика выбирается внизу страницы «Комплекты» на вкладке «Макросы и комплекты»; «Авто» берёт комплект специализации облика (Кошка, Медведь, Баланс). Обычный, походный и водный облики ничего не меняют.",
})

-- Added 2026-12-19
GSI_AddTranslations("ruRU", {
    -- UI/UI_Modals.lua
    ["Cat, Bear and Moonkin Form can put on a set of their own"] = "Облики кошки, медведя и лунного совуха могут надевать свой комплект",
})

-- Added 2026-12-21
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["the other faction's"] = "другой фракции",
    ["binds when picked up: for %s only"] = "персональный: только для профессии «%s»",
    ["Show unavailable"] = "Показывать недоступные",
    ["Also the gear your character cannot get: the other faction's PvP rewards, vendors, quests and reputations, and crafted gear that binds when picked up, of a profession you do not have. Their sources are in red."] = "Также снаряжение, которое ваш персонаж получить не может: награды PvP, торговцы, задания и репутации другой фракции, а также созданные вещи, которые становятся персональными при получении, если у вас нет нужной профессии. Их источники выделены красным.",
    -- UI/UI_Modals.lua
    ["Only what you can get"] = "Только доступное",
    ["The other side's PvP gear and crafts you cannot use left out"] = "Без PvP-снаряжения другой стороны и чужого персонального крафта",
})

-- Added 2026-12-22
GSI_AddTranslations("ruRU", {
    -- UI/UI_Tab_Recs.lua
    ["All stats"] = "Все характеристики",
    ["All resistances"] = "Все сопротивления",
    ["Weapon damage"] = "Урон оружия",
    ["Cannot be had yet: its raid is not open."] = "Пока не получить: рейд ещё не открыт.",
    ["Click: close the list."] = "Клик: закрыть список.",
    ["Click: every enchantment, armor kit and other improvement for this item."] = "Клик: все чары, накладки и другие улучшения для этой вещи.",
    ["Not open yet"] = "Ещё не открыто",
    -- UI/UI_Modals.lua
    ["The best for each item; a click lists all, armor kits included"] = "Лучшие для каждой вещи; по клику все, с накладками",
})
