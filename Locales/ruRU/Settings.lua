-- GearSetImprover: Russian texts of the Settings tab, the game's Options page,
-- the EllesmereUI section, the minimap button and the character side tab
GSI_AddTranslations("ruRU", {
    -- ---------------------------------------------------------------
    -- Spec names (data stays English, translated where displayed)
    -- ---------------------------------------------------------------
    ["Spec %d"] = "Спек %d",

    -- ---------------------------------------------------------------
    -- Profile labels and modes (GetClassProfiles, minimap tooltip)
    -- ---------------------------------------------------------------
    ["Threat"] = "Угроза",
    ["Single"] = "Одна цель",
    ["AoE / Raid"] = "АоЕ / рейд",
    ["ST"] = "1 цель",
    ["AoE"] = "АоЕ",
    ["%s (Survival)"] = "%s (Выживание)",
    ["%s (Threat / DMG)"] = "%s (Угроза / урон)",
    ["%s (Single Target / Direct)"] = "%s (Одна цель / прямое)",
    ["%s (AoE / Raid)"] = "%s (АоЕ / рейд)",
    ["DPS"] = "Урон",
    ["%s (DPS)"] = "%s (урон)",
    ["%s (Single Target)"] = "%s (Одна цель)",
    ["%s (AoE / Trash)"] = "%s (АоЕ / треш)",

    -- ---------------------------------------------------------------
    -- Settings tab
    -- ---------------------------------------------------------------
    ["Addon Settings"] = "Настройки аддона",
    ["All addon settings are in the WoW Interface Options, and with EllesmereUI in its options panel (GearSetImprover section)."] = "Все настройки аддона находятся в настройках интерфейса WoW, а при наличии EllesmereUI — в его панели настроек (раздел GearSetImprover).",
    ["Open Settings"] = "Открыть настройки",
    ["|cffffcc00Disenchant Clean-up Macro|r"] = "|cffffcc00Макрос очистки: распыление|r",
    ["Click or drag to place a macro ('GSI: DE Clean') on your Action Bar that disenchants obsolete gear items from the Clean-up list one by one."] = "Нажмите или перетащите, чтобы поместить на панель команд макрос ('GSI: DE Clean'), который по одному распыляет устаревшие предметы из списка очистки.",
    ["|cff00ff00Click / Drag:|r Attach macro to cursor"] = "|cff00ff00Клик / перетаскивание:|r взять макрос на курсор",
    ["General Options"] = "Общие настройки",
    ["Disables all chat messages from the addon (e.g. login greeting, gear notifications, profile confirmations)."] = "Отключает все сообщения аддона в чате (приветствие при входе, уведомления об экипировке, подтверждения профилей).",
    ["Show Clean-up sell window at merchant"] = "Окно продажи у торговца",
    ["Automatically docks the Clean-up sell panel next to the merchant window with a 'Sell All' button."] = "Автоматически прикрепляет панель продажи очистки к окну торговца с кнопкой 'Продать всё'.",
    ["Detect the specialization from your talents (follows respecs)"] = "Определять специализацию по талантам (следует за переобучением)",
    ["Auto-detect specialization"] = "Автоопределение специализации",
    ["Uses the talent tree with the most points. Picking a spec in the header dropdown (or /gsi spec <name>) pins it and turns this off; /gsi spec auto turns it back on."] = "Используется ветка талантов с наибольшим числом очков. Выбор специализации в выпадающем списке в заголовке (или /gsi spec <name>) закрепляет ее и отключает эту опцию; /gsi spec auto включает ее снова.",
    ["Feral druids: talents cannot tell Cat from Bear, so your last Cat/Bear pick decides."] = "Друиды-ферал: по талантам нельзя отличить Кошку от Медведя, поэтому решает ваш последний выбор Кошки или Медведя.",
    ["Equip the spec's set when your spec changes"] = "Надевать комплект специализации при ее смене",
    ["Equip set on spec change"] = "Надевать комплект при смене специализации",
    ["When the talent-detected spec changes, the new spec's set (its card below) is put on, after combat if you are fighting; with several sets you choose one. Its weights go on with it."] = "Когда определенная по талантам специализация меняется, надевается комплект новой специализации (его карточка ниже), а в бою — после боя; если комплектов несколько, вы выбираете один. Его веса включаются вместе с ним.",
    ["Tooltips: a line for every Equipment Set of every spec"] = "Подсказки: строка для каждого комплекта каждой специализации",
    ["Compare with every spec's sets"] = "Сравнение с комплектами всех специализаций",
    ["Every spec of your class gets one tooltip line per set on its card, scored with the set's weights (a set that keeps the weights: the spec's ticked or current mode)."] = "Каждая специализация вашего класса получает в подсказке по одной строке на каждый комплект из своей карточки; оценка считается по весам комплекта (комплект, сохраняющий веса: отмеченный или текущий режим специализации).",
    ["Your active spec keeps its lines against the gear you wear and adds its sets that are not on now. Off: only the ticked lines, all against the gear you wear."] = "Активная специализация сохраняет свои строки относительно надетой экипировки и добавляет свои комплекты, которые сейчас не надеты. Выкл.: только отмеченные строки, все относительно надетой экипировки.",
    ["|cff888888No other Equipment Sets|r"] = "|cff888888Других комплектов экипировки нет|r",
    ["|cff888888Weights: keep|r"] = "|cff888888Веса: оставить|r",
    ["Weights: %s"] = "Веса: %s",
    ["Remove"] = "Убрать",
    ["Talent group for this spec"] = "Группа талантов для этой специализации",
    ["Dual specialization is not learned: /gsi go only puts on the gear."] = "Двойная специализация не изучена: /gsi go только надевает экипировку.",
    ["Group %d"] = "Группа %d",
    ["%s (active)"] = "%s (активна)",
    ["Click: Auto, Group 1, Group 2. Auto takes the only group whose most-used tree is this spec's; choose the group when both use the same tree (a Cat and a Bear build)."] = "Клик: Авто, группа 1, группа 2. Авто выбирает единственную группу, где основная ветка талантов — эта специализация; выберите группу сами, если в обеих одна и та же ветка (билды Кошки и Медведя).",
    ["Used by /gsi go <spec>. The 'GSI Dual Spec' macro (/gsi toggle) just switches to the other group and puts on the gear of the spec it plays."] = "Используется командой /gsi go <spec>. Макрос 'GSI Dual Spec' (/gsi toggle) просто переключает на другую группу и надевает экипировку той специализации, за которую вы играете.",
    ["Show this mode in item tooltips. With set comparisons enabled, the tooltip uses a matching saved set when available."] = "Показывает оценку для этого режима в подсказках предметов. Если сравнение с комплектами включено, подсказка использует подходящий сохранённый комплект.",
    ["+ Add set"] = "+ Комплект",
    ["Add an Equipment Set to this spec"] = "Добавить комплект экипировки к этой специализации",
    ["With several sets, switching to the spec asks which one to put on. A set's weights button says which weights it turns on."] = "Если комплектов несколько, при переключении на специализацию спрашивается, какой надеть. Кнопка весов комплекта показывает, какие веса он включает.",
    ["Back to Auto"] = "Вернуть авто",
    ["The card lists the sets GSI saves for the spec again (\"Cat ST\", \"Resto AoE\", ...), also those it saves later."] = "В карточке снова перечисляются комплекты, которые GSI сохраняет для специализации («Кошка», «Исцеление АоЕ», ...), в том числе сохраненные позже.",
    ["|cffff4444%s (missing)|r"] = "|cffff4444%s (отсутствует)|r",
    ["Weights this set turns on"] = "Веса, которые включает комплект",
    ["When the set goes on while you play this spec (here, the \"which set?\" prompt, /gsi go, the dual spec macro or the character pane's Equipment Manager), GSI switches to these weights as the mode dropdown in the header does. Tooltip lines for this set are scored with them."] = "Когда комплект надевается, пока вы играете за эту специализацию (здесь, в запросе \"какой комплект?\", командой /gsi go, макросом двойной специализации или менеджером экипировки на панели персонажа), GSI переключается на эти веса, как выпадающий список режима в заголовке. По ним же оцениваются строки подсказки для этого комплекта.",
    ["Click: %s, %s, keep (the set leaves the weights as they are)."] = "Клик: %s, %s, оставить (комплект не меняет веса).",
    ["Click: %s, %s, %s, keep (the set leaves the weights as they are)."] = "Клик: %s, %s, %s, оставить (комплект не меняет веса).",
    ["No set: switching to this spec puts on the best gear in your bags (/gsi go)."] = "Нет комплекта: при переключении на эту специализацию надевается лучшая экипировка из сумок (/gsi go).",
    ["No set yet: GSI saves one when it equips gear for the spec (/gsi equip), or add one of yours."] = "Комплекта пока нет: GSI сохранит его, когда наденет экипировку для специализации (/gsi equip), или добавьте свой.",
    ["|cff888888Your own list|r"] = "|cff888888Ваш собственный список|r",
    ["|cff888888Auto: the sets GSI saved for the spec|r"] = "|cff888888Авто: комплекты, сохраненные GSI для специализации|r",
    ["|cff888888Talents: -|r"] = "|cff888888Таланты: -|r",
    ["Talents: Group %d"] = "Таланты: группа %d",
    ["Talents: Auto |cff888888(%s)|r"] = "Таланты: авто |cff888888(%s)|r",

    -- ---------------------------------------------------------------
    -- Game options page (Options > AddOns)
    -- ---------------------------------------------------------------
    ["Changelog"] = "Что нового",
    ["Log Export"] = "Экспорт лога",
    ["Credits"] = "Авторы",
    ["|cff888888Status: Locked in place|r"] = "|cff888888Состояние: закреплен на месте|r",
    ["|cff00ff00Movable Mode Active – Drag box on screen, then click Lock.|r"] = "|cff00ff00Режим перемещения включен: перетащите рамку на экране, затем нажмите «Закрепить якорь».|r",

    -- ---------------------------------------------------------------
    -- EllesmereUI section
    -- ---------------------------------------------------------------
    ["General"] = "Общее",
    ["Upgrade Toasts"] = "Уведомления",
    ["Clean-up"] = "Очистка",
    ["Enable GearSetImprover"] = "Включить GearSetImprover",
    ["Scores in tooltips, upgrade toasts and the GSI window."] = "Оценки в подсказках, уведомления об улучшениях и окно GSI.",
    ["Show the minimap button"] = "Показывать кнопку у миникарты",
    ["Silent mode (no chat output)"] = "Тихий режим (без вывода в чат)",
    ["SCORING"] = "ОЦЕНКА",
    ["Ignore item enchants"] = "Игнорировать чары предметов",
    ["Scores leave enchants out, so an item is judged by itself: on item tooltips and icons, in GSI's window and in the score of another player's gear alike. Off, they count in all of these."] = "Оценки не учитывают чары, поэтому предмет оценивается сам по себе: в подсказках и на значках предметов, в окне GSI и в оценке экипировки другого игрока. Если выключить, чары учитываются везде.",
    ["Include situational effects"] = "Учитывать ситуативные эффекты",
    ["Save Equipment Sets when GSI equips gear"] = "Сохранять комплекты, когда GSI надевает экипировку",
    ["/gsi equip saves what it put on as the spec's set (\"Cat ST\", \"Resto AoE\", ...)."] = "/gsi equip сохраняет надетое как комплект специализации («Кошка», «Исцеление АоЕ», ...).",
    ["Debug: stat weights in tooltips"] = "Отладка: веса характеристик в подсказках",
    ["WINDOW"] = "ОКНО",
    ["Drag the window's bottom right corner to make it bigger. Its size and place are the same for all your characters."] = "Потяните правый нижний угол окна, чтобы увеличить его. Размер и положение окна одинаковы для всех ваших персонажей.",
    ["Reset size and position"] = "Сбросить размер и положение",
    ["Show upgrade toasts"] = "Показывать уведомления об улучшениях",
    ["A toast when an item you pick up is an upgrade, with a button that puts it on. After a spec change toasts wait until the spec's set is on."] = "Уведомление, когда подобранный предмет — улучшение, с кнопкой, которая надевает его. После смены специализации уведомления ждут, пока будет надет комплект специализации.",
    ["Pulsing glow"] = "Пульсирующее свечение",
    ["Alert sound"] = "Звуковой сигнал",
    ["Display duration (seconds)"] = "Длительность показа (сек.)",
    ["Test toast"] = "Проверить уведомление",
    ["POSITION"] = "ПОЗИЦИЯ",
    ["Move the toast"] = "Переместить уведомление",
    ["Reset position"] = "Сбросить позицию",
    ["Sell window at the merchant"] = "Окно продажи у торговца",
    ["A window docked to the merchant with the Clean-up list and 'Sell All'."] = "Окно, прикрепленное к торговцу, со списком очистки и кнопкой 'Продать всё'.",
    ["SPEC AND GEAR"] = "СПЕЦИАЛИЗАЦИЯ И ЭКИПИРОВКА",
    ["Detect the spec from your talents"] = "Определять специализацию по талантам",
    ["Follows respecs and dual spec. Picking a spec in the GSI window's header pins it and turns this off. Feral druids: your last Cat or Bear pick decides."] = "Следует за переобучением и двойной специализацией. Выбор специализации в заголовке окна GSI закрепляет ее и отключает эту опцию. Друиды-ферал: решает ваш последний выбор Кошки или Медведя.",
    ["After a spec change the spec's set goes on (after combat if you are fighting); with several sets you pick one. Its weights go on with it."] = "После смены специализации надевается ее комплект (после боя, если вы сражаетесь); если комплектов несколько, вы выбираете один. Его веса включаются вместе с ним.",
    ["Tooltips: a line for every set of every spec"] = "Подсказки: строка для каждого комплекта каждой специализации",
    ["Every spec gets a tooltip line per set on its page, scored with the set's weights. Off: only the ticked lines, against the gear you wear."] = "Каждая специализация получает строку подсказки на каждый комплект на своей странице; оценка считается по весам комплекта. Выкл.: только отмеченные строки, относительно надетой экипировки.",
    ["Auto"] = "Авто",

    -- ---------------------------------------------------------------
    -- Minimap button and character side tab
    -- ---------------------------------------------------------------
    ["Profile: |cff00ff00%s|r (%s)"] = "Профиль: |cff00ff00%s|r (%s)",
    ["Current GSI Score: |cff00ff00%.1f|r (%s)"] = "Текущая оценка GSI: |cff00ff00%.1f|r (%s)",
    ["|cff00ff00Left-Click:|r Open / Close Menu"] = "|cff00ff00ЛКМ:|r открыть / закрыть меню",
    ["|cff00ff00Right-Click:|r Equip Best Available Gear"] = "|cff00ff00ПКМ:|r надеть лучшую доступную экипировку",
    ["|cff00ff00Shift + Left-Click:|r Equip Best Available Gear"] = "|cff00ff00Shift + ЛКМ:|r надеть лучшую доступную экипировку",
    ["|cff00ff00Drag:|r Move Minimap Icon"] = "|cff00ff00Перетаскивание:|r переместить значок у миникарты",
    ["Gear optimization & Best Available Gear."] = "Оптимизация экипировки и лучшая доступная экипировка.",
    ["Gear Score: |cffffffff%.1f|r"] = "Оценка экипировки: |cffffffff%.1f|r",
    ["|cff00ff00Left-Click:|r Toggle Addon window"] = "|cff00ff00ЛКМ:|r показать / скрыть окно аддона",
})

-- Sets and weights follow each other
GSI_AddTranslations("ruRU", {
    ["A set you put on turns its spec and weights on"] = "Надетый комплект включает свой спек и веса",
    ["Set changes the weights"] = "Комплект меняет веса",
    ["Putting on one of the sets on the cards below (here, with the Equipment Manager or another addon) makes its spec the one scored and turns its weights on. The spec your talents play goes back to Auto."] = "Когда вы надеваете комплект из карточек ниже (здесь, через менеджер экипировки или другой аддон), его специализация становится оцениваемой и включаются его веса. Специализация ваших текущих талантов возвращает режим «Авто».",
    ["Weights picked in GSI put on their set"] = "Веса, выбранные в GSI, надевают свой комплект",
    ["Weights put on their set"] = "Веса надевают комплект",
    ["Picking a mode or a spec in the GSI window's header (or /gsi mode, /gsi spec) puts on that spec's set for those weights, after combat if you are fighting. A spec without a set for them: its only set, or you choose one."] = "Выбор режима или специализации в шапке окна GSI (или /gsi mode, /gsi spec) надевает комплект этой специализации для этих весов, в бою — после боя. Если такого комплекта нет: единственный комплект специализации или выбор из нескольких.",
    ["Putting on one of the sets on the spec pages (with the Equipment Manager, another addon or GSI) makes its spec the one scored and turns its weights on. The spec your talents play goes back to Auto."] = "Когда вы надеваете комплект со страниц специализаций (через менеджер экипировки, другой аддон или GSI), его специализация становится оцениваемой и включаются его веса. Специализация ваших текущих талантов возвращает режим «Авто».",
})

-- Item level requirement option
GSI_AddTranslations("ruRU", {
    ["Ignore item level requirements"] = "Игнорировать требование уровня",
    ["Items above your level count as usable: Best in Bag and its Equip buttons offer them, and upgrade toasts show them however far above your level they are. The game decides whether one can be put on; an item it refuses goes back to the bag. Tooltips and Clean-up always compare them."] = "Предметы выше вашего уровня считаются доступными: «Лучшее в сумках» и его кнопки «Надеть» предлагают их, а уведомления об улучшениях показываются, на сколько бы уровней выше они ни были. Можно ли надеть предмет, решает игра; если она откажет, предмет вернётся в сумку. Подсказки и «Очистка» сравнивают такие предметы всегда.",
    ["Also suggest lighter armor, such as leather for a warrior"] = "Предлагать и более лёгкую броню, например кожаную воину",
    ["Best in Bag, upgrade toasts, tooltip comparisons and Recommendations also offer armor lighter than your class's main type: cloth for druids and rogues; cloth, leather and mail for warriors and paladins. Off, they offer the main type only. Clean-up keeps its own option."] = "«Лучшее в сумках», уведомления об улучшениях, сравнения в подсказках и «Рекомендации» предлагают и броню легче основной для класса: ткань друидам и разбойникам; ткань, кожу и кольчугу воинам и паладинам. Если выключено, предлагается только основной тип. У «Очистки» своя настройка.",
})

-- Disenchant Value Warning settings
GSI_AddTranslations("ruRU", {
    ["Disenchant Value Warning"] = "Предупреждение о цене распыления",
    ["Uses Simple Disenchant Tooltip (plus TSM/Auctionizer/Auctionator) to warn before disenchanting if the expected material value is lower than Vendor or Auction House price."] = "Использует Simple Disenchant Tooltip (а также TSM/Auctionizer/Auctionator), чтобы предупредить перед распылением, если ожидаемая стоимость материалов ниже цены торговца или аукциона.",
    ["Warn when disenchant value is lower"] = "Предупреждать, если распыление невыгодно",
    ["Uses Simple Disenchant Tooltip (plus TSM/Auctionizer) to warn before disenchanting if expected value is below Vendor or AH price."] = "Использует Simple Disenchant Tooltip (и TSM/Auctionizer), чтобы предупредить перед распылением, если ожидаемая стоимость ниже цены торговца или аукциона.",
    ["Compare AH price on Soulbound items too"] = "Сравнивать цену аукциона и для персональных",
    ["Unbound (BoE) items always compare against AH prices. Enable this to also compare AH prices on Soulbound items."] = "Неперсональные (BoE) предметы всегда сравниваются с аукционом. Включите, чтобы сравнивать и персональные предметы.",
})
