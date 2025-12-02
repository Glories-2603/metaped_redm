let currentGender = 'male';
let categories = [];
let currentCategory = null;
let items = [];
let resourceName = null; // Имя ресурса, полученное от клиента

// Инициализация
window.addEventListener('message', function(event) {
    const data = event.data;
    
    if (data.action === 'openMenu') {
        // Устанавливаем пол из данных или определяем автоматически
        currentGender = data.gender || 'male';
        // Сохраняем имя ресурса, если передано
        if (data.resourceName) {
            resourceName = data.resourceName;
            console.log('Resource name received from client:', resourceName);
        }
        console.log('Opening menu with gender:', currentGender);
        openMenu();
        // Небольшая задержка перед загрузкой категорий
        setTimeout(() => {
            loadCategories();
        }, 100);
    } else if (data.action === 'closeMenu') {
        closeMenu();
    } else if (data.action === 'updateCategories') {
        categories = data.categories || [];
        renderCategories();
    } else if (data.action === 'updateItems') {
        items = data.items || [];
        renderItems();
    }
});

// Открыть меню
function openMenu() {
    console.log('Opening menu...');
    document.getElementById('menu-container').classList.remove('hidden');
    document.getElementById('categories-screen').classList.add('active');
    document.getElementById('items-screen').classList.remove('active');
    currentCategory = null;
    // Обновляем текст кнопки пола
    const genderBtn = document.getElementById('gender-btn');
    if (genderBtn) {
        genderBtn.textContent = currentGender === 'male' ? 'Мужской' : 'Женский';
    }
}

// Закрыть меню
function closeMenu() {
    document.getElementById('menu-container').classList.add('hidden');
    fetch(`https://${GetParentResourceName()}/closeMenu`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({})
    });
}

// Загрузить категории
function loadCategories() {
    showLoading();
    const resourceName = GetParentResourceName();
    const url = `https://${resourceName}/getCategories`;
    console.log('Loading categories from:', url, 'Gender:', currentGender);
    
    fetch(url, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8'
        },
        body: JSON.stringify({ gender: currentGender })
    }).then(response => {
        console.log('Response status:', response.status);
        if (!response.ok) {
            return response.text().then(text => {
                console.error('Response error:', text);
                throw new Error('Network response was not ok: ' + response.status);
            });
        }
        return response.json();
    })
    .then(data => {
        console.log('Categories received:', data);
        if (data.success === false) {
            throw new Error(data.error || 'Ошибка загрузки категорий');
        }
        categories = data.categories || [];
        hideLoading();
        if (categories.length === 0) {
            const list = document.getElementById('categories-list');
            list.innerHTML = '<div class="empty-state">Категории не найдены. Проверьте консоль игры (F8).</div>';
        } else {
            renderCategories();
        }
    }).catch(error => {
        console.error('Error loading categories:', error);
        hideLoading();
        const list = document.getElementById('categories-list');
        list.innerHTML = '<div class="empty-state">Ошибка загрузки категорий: ' + error.message + '<br>Проверьте консоль (F8) и консоль браузера (F12)</div>';
    });
}

// Отобразить категории
function renderCategories(filteredCategories = null) {
    const list = document.getElementById('categories-list');
    const catsToRender = filteredCategories || categories;
    
    list.innerHTML = '';
    
    console.log('Rendering categories:', catsToRender);
    
    if (catsToRender.length === 0) {
        list.innerHTML = '<div class="empty-state">Категории не найдены. Попробуйте перезагрузить меню.</div>';
        return;
    }
    
    catsToRender.forEach(category => {
        const item = document.createElement('div');
        item.className = 'menu-item';
        item.innerHTML = `
            <span class="item-name">${category.name || category}</span>
            <span class="item-count">${category.count || 0}</span>
            <span class="item-arrow">→</span>
        `;
        item.addEventListener('click', () => {
            selectCategory(category.name || category);
        });
        list.appendChild(item);
    });
}

// Выбрать категорию
function selectCategory(categoryName) {
    currentCategory = categoryName;
    document.getElementById('category-title').textContent = categoryName;
    document.getElementById('categories-screen').classList.remove('active');
    document.getElementById('items-screen').classList.add('active');
    
    showLoading();
    fetch(`https://${GetParentResourceName()}/getItems`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({ 
            category: categoryName,
            gender: currentGender 
        })
    }).then(response => response.json())
    .then(data => {
        items = data.items || [];
        hideLoading();
        renderItems();
    }).catch(error => {
        console.error('Error loading items:', error);
        hideLoading();
    });
}

// Отобразить предметы
function renderItems(filteredItems = null) {
    const list = document.getElementById('items-list');
    const itemsToRender = filteredItems || items;
    
    list.innerHTML = '';
    
    if (itemsToRender.length === 0) {
        list.innerHTML = '<div class="empty-state">Предметы не найдены</div>';
        return;
    }
    
    itemsToRender.forEach((item, index) => {
        const itemElement = document.createElement('div');
        itemElement.className = 'menu-item';
        itemElement.innerHTML = `
            <span class="item-name">${index + 1}. ${item}</span>
        `;
        itemElement.addEventListener('click', () => {
            applyItem(item, index + 1);
        });
        list.appendChild(itemElement);
    });
}

// Применить предмет
function applyItem(itemName, index) {
    showLoading();
    fetch(`https://${GetParentResourceName()}/applyItem`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json'
        },
        body: JSON.stringify({ 
            category: currentCategory,
            itemName: itemName,
            index: index,
            gender: currentGender 
        })
    }).then(response => response.json())
    .then(data => {
        hideLoading();
        if (data.success) {
            // Показываем параметры применения
            if (data.params) {
                showParamsModal(data.params);
            }
            console.log('Item applied:', itemName);
        } else {
            alert('Ошибка применения предмета: ' + (data.error || 'Неизвестная ошибка'));
        }
    }).catch(error => {
        console.error('Error applying item:', error);
        hideLoading();
        alert('Ошибка применения предмета');
    });
}

// Показать модальное окно с параметрами
function showParamsModal(params) {
    const modal = document.getElementById('params-modal');
    const content = document.getElementById('params-content');
    
    // Форматируем hex значения с учетом отрицательных чисел
    function formatHex(value) {
        // Преобразуем в 32-битное беззнаковое число
        const unsigned = value >>> 0;
        return '0x' + unsigned.toString(16).toUpperCase().padStart(8, '0');
    }
    
    content.innerHTML = `
        <div class="success-message">
            ✓ Предмет применен успешно!
        </div>
        <div class="param-item">
            <span class="param-label">Компонент:</span>
            <span class="param-value">${params.componentName || 'N/A'}</span>
        </div>
        <div class="param-item">
            <span class="param-label">Категория:</span>
            <span class="param-value">${params.category || 'N/A'}</span>
        </div>
        <div class="param-item">
            <span class="param-label">drawableHash:</span>
            <span class="param-value hex">${formatHex(params.drawableHash)}<br><span class="number">(${params.drawableHash})</span></span>
        </div>
        <div class="param-item">
            <span class="param-label">albedoHash:</span>
            <span class="param-value hex">${formatHex(params.albedoHash)}<br><span class="number">(${params.albedoHash})</span></span>
        </div>
        <div class="param-item">
            <span class="param-label">normalHash:</span>
            <span class="param-value hex">${formatHex(params.normalHash)}<br><span class="number">(${params.normalHash})</span></span>
        </div>
        <div class="param-item">
            <span class="param-label">materialHash:</span>
            <span class="param-value hex">${formatHex(params.materialHash)}<br><span class="number">(${params.materialHash})</span></span>
        </div>
        <div class="param-item">
            <span class="param-label">palette:</span>
            <span class="param-value hex">${formatHex(params.palette)}<br><span class="number">(${params.palette})</span></span>
        </div>
        <div class="param-item">
            <span class="param-label">tint0:</span>
            <span class="param-value number">${params.tint0}</span>
        </div>
        <div class="param-item">
            <span class="param-label">tint1:</span>
            <span class="param-value number">${params.tint1}</span>
        </div>
        <div class="param-item">
            <span class="param-label">tint2:</span>
            <span class="param-value number">${params.tint2}</span>
        </div>
        <div class="param-item">
            <span class="param-label">wearableStateHash:</span>
            <span class="param-value hex">${formatHex(params.wearableStateHash)}<br><span class="number">(${params.wearableStateHash})</span><br><span style="color: rgba(255,255,255,0.6); font-size: 12px;">[${params.category || 'N/A'}]</span></span>
        </div>
        <div class="param-item">
            <span class="param-label">shopItemHash:</span>
            <span class="param-value hex">${formatHex(params.shopItemHash)}<br><span class="number">(${params.shopItemHash})</span></span>
        </div>
    `;
    
    modal.classList.remove('hidden');
}

// Закрыть модальное окно
function closeParamsModal() {
    document.getElementById('params-modal').classList.add('hidden');
}

// Поиск категорий
document.getElementById('category-search').addEventListener('input', function(e) {
    const searchTerm = e.target.value.toLowerCase();
    if (searchTerm === '') {
        renderCategories();
        return;
    }
    
    const filtered = categories.filter(cat => 
        cat.name.toLowerCase().includes(searchTerm)
    );
    renderCategories(filtered);
});

// Поиск предметов
document.getElementById('item-search').addEventListener('input', function(e) {
    const searchTerm = e.target.value.toLowerCase();
    if (searchTerm === '') {
        renderItems();
        return;
    }
    
    const filtered = items.filter(item => 
        item.toLowerCase().includes(searchTerm)
    );
    renderItems(filtered);
});

// Кнопка назад
document.getElementById('back-btn').addEventListener('click', function() {
    document.getElementById('items-screen').classList.remove('active');
    document.getElementById('categories-screen').classList.add('active');
    document.getElementById('item-search').value = '';
    currentCategory = null;
});

// Кнопка закрытия
document.getElementById('close-btn').addEventListener('click', closeMenu);

// Кнопка закрытия модального окна
document.getElementById('close-modal-btn').addEventListener('click', closeParamsModal);

// Закрытие модального окна при клике вне его
document.getElementById('params-modal').addEventListener('click', function(e) {
    if (e.target === this) {
        closeParamsModal();
    }
});

// Переключение пола
document.getElementById('gender-btn').addEventListener('click', function() {
    currentGender = currentGender === 'male' ? 'female' : 'male';
    this.textContent = currentGender === 'male' ? 'Мужской' : 'Женский';
    loadCategories();
});

// Показать загрузку
function showLoading() {
    document.getElementById('loading').classList.remove('hidden');
}

// Скрыть загрузку
function hideLoading() {
    document.getElementById('loading').classList.add('hidden');
}

// Закрытие по ESC
document.addEventListener('keydown', function(e) {
    if (e.key === 'Escape') {
        const modal = document.getElementById('params-modal');
        if (!modal.classList.contains('hidden')) {
            closeParamsModal();
        } else {
            const menu = document.getElementById('menu-container');
            if (!menu.classList.contains('hidden')) {
                closeMenu();
            }
        }
    }
});

// Получить имя ресурса
function GetParentResourceName() {
    // Если имя ресурса уже получено от клиента, используем его
    if (resourceName) {
        return resourceName;
    }
    
    // В FiveM/RedM NUI, имя ресурса обычно является hostname без префикса "cfx-nui-"
    // Формат URL: https://cfx-nui-resource-name/ или http://cfx-nui-resource-name/
    const hostname = window.location.hostname;
    
    // Убираем порт если есть
    let resName = hostname.split(':')[0];
    
    // Убираем префикс "cfx-nui-" если он есть
    if (resName && resName.startsWith('cfx-nui-')) {
        resName = resName.substring(8); // Убираем "cfx-nui-" (8 символов)
    }
    
    // Если hostname пустой или localhost, пробуем получить из pathname
    if (!resName || resName === 'localhost' || resName === '127.0.0.1' || resName === '') {
        const path = window.location.pathname;
        const parts = path.split('/').filter(p => p);
        // Обычно путь содержит имя ресурса перед /html/
        for (let i = 0; i < parts.length; i++) {
            if (parts[i] === 'html') {
                if (i > 0) {
                    resName = parts[i - 1];
                    break;
                }
            }
        }
    }
    
    // Если все еще пусто, используем имя по умолчанию
    if (!resName || resName === '') {
        resName = 'metaped_assets_map-main';
    }
    
    console.log('Resource name:', resName, 'Hostname:', hostname, 'Pathname:', window.location.pathname);
    return resName;
}
