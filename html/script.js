class TraderSystem {
    constructor() {
        this.currentTrader = null;
        this.playerData = null;
        this.traderItems = [];
        this.playerInventory = [];
        this.currentTab = 'buy';
        this.itemImagePath = '';
        this.itemImageLowerCase = true;

        this.init();
    }
    
    init() {
        // Listen for messages from Lua
        const self = this;
        window.addEventListener('message', function(event) {
            let d = event.data;
            if (typeof d === 'string') { try { d = JSON.parse(d); } catch (e) { d = {}; } }
            d = d || {};
            if (d.action === 'showNotification') {
                self.showNotification(d.message || '', d.type || 'info', d.transaction === true);
                return;
            }
            switch (d.action) {
                case 'openTrader':
                    self.openTrader(d);
                    break;
                case 'closeTrader':
                    self.closeTraderUI(true);
                    break;
                case 'updateTraderData':
                    self.updateTraderData(d);
                    break;
                case 'refreshInventory':
                    self.refreshInventory();
                    break;
            }
        });
        
        // Setup event listeners
        this.setupEventListeners();
        
        // Setup tab switching
        this.setupTabs();
    }
    
    setupEventListeners() {
        // Close modal
        document.querySelector('.close-modal').addEventListener('click', () => {
            this.closeModal();
        });
        
        // Quantity buttons
        document.getElementById('increaseQty').addEventListener('click', () => {
            const input = document.getElementById('itemQuantity');
            input.value = parseInt(input.value) + 1;
        });
        
        document.getElementById('decreaseQty').addEventListener('click', () => {
            const input = document.getElementById('itemQuantity');
            if (input.value > 1) {
                input.value = parseInt(input.value) - 1;
            }
        });
        
        // Modal action buttons
        document.getElementById('modalBuyBtn').addEventListener('click', () => {
            this.buyItem();
        });
        
        document.getElementById('modalSellBtn').addEventListener('click', () => {
            this.sellItem();
        });
        
        // Close modal on background click
        document.getElementById('itemModal').addEventListener('click', (e) => {
            if (e.target === document.getElementById('itemModal')) {
                this.closeModal();
            }
        });
        
        // Search functionality
        document.getElementById('buySearch').addEventListener('input', (e) => {
            this.filterItems('buy', e.target.value);
        });
        
        document.getElementById('sellSearch').addEventListener('input', (e) => {
            this.filterItems('sell', e.target.value);
        });

        // Close trader button
        const btnClose = document.getElementById('btnCloseTrader');
        if (btnClose) btnClose.addEventListener('click', () => this.closeTraderUI());
    }
    
    closeTraderUI(skipCallback) {
        if (this.tipInterval) { clearInterval(this.tipInterval); this.tipInterval = null; }
        const container = document.getElementById('trader-container');
        if (container) container.style.display = 'none';
        if (skipCallback) return;
        fetch(`https://${GetParentResourceName()}/closeTrader`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).catch(function() {});
    }
    
    setupTabs() {
        const tabButtons = document.querySelectorAll('.tab-btn, .eft-action-btn');
        tabButtons.forEach(button => {
            button.addEventListener('click', () => {
                const tabName = button.dataset.tab;
                if (tabName) this.switchTab(tabName);
            });
        });
    }
    
    openTrader(data) {
        this.currentTrader = data.trader;
        this.allowedTrader = data.trader; // only this trader is clickable; others greyed out (you're at this ped)
        this.playerData = data.playerData || {};
        this.traderItems = data.items || [];
        this.playerInventory = data.playerInventory || [];
        if (data.Traders) window.Traders = data.Traders;
        this.itemImagePath = data.itemImagePath || '';
        this.itemImageLowerCase = data.itemImageLowerCase !== false;
        this.tips = (data.config && data.config.Tips) || data.tips || [];

        this.playerData.total_spent = Number(this.playerData.total_spent) || 0;
        this.playerData.total_sold = Number(this.playerData.total_sold) || 0;
        this.playerData.reputation = Number(this.playerData.reputation) || 0;
        this.playerData.loyalty_level = Math.max(1, Math.min(4, Number(this.playerData.loyalty_level) || 1));

        // Update UI
        this.updateTraderInfo();
        this.renderTraderList();
        this.renderStash();
        this.switchTab('buy');

        // Show container
        const container = document.getElementById('trader-container');
        if (container) {
            container.style.display = 'flex';
            container.style.visibility = 'visible';
            container.style.opacity = '1';
        }
        this.showTip();
        if (this.tipInterval) clearInterval(this.tipInterval);
        if (this.tips.length > 1) {
            this.tipInterval = setInterval(() => this.showTip(), 8000);
        }
    }

    showTip() {
        const el = document.getElementById('eftTipBar');
        if (!el) return;
        if (!this.tips || this.tips.length === 0) {
            el.textContent = '';
            el.style.display = 'none';
            return;
        }
        const tip = this.tips[Math.floor(Math.random() * this.tips.length)];
        el.textContent = tip;
        el.style.display = 'block';
    }
    
    updateTraderInfo() {
        const trader = window.Traders && window.Traders[this.currentTrader];
        const nameEl = document.getElementById('traderName');
        const descEl = document.getElementById('traderDescription');
        const portraitEl = document.getElementById('traderPortrait');
        if (nameEl) nameEl.textContent = trader ? trader.name : 'Trader';
        if (descEl) descEl.textContent = trader ? (trader.description || '') : '';
        if (portraitEl && this.currentTrader) {
            const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'gulag_ttraders';
            portraitEl.src = `nui://${res}/html/images/traders/${this.currentTrader}.png`;
            portraitEl.alt = trader ? trader.name : this.currentTrader;
            portraitEl.onerror = function() { this.style.display = 'none'; };
            portraitEl.style.display = '';
        }
        
        this.updateLoyaltyDisplay();
        const spent = Number(this.playerData.total_spent) || 0;
        const rep = Number(this.playerData.reputation) || 0;
        const cash = (this.playerData.money && this.playerData.money.cash) != null ? this.playerData.money.cash : 0;
        const cashEl = document.getElementById('eftPlayerCash');
        const spentEl = document.getElementById('eftSpent');
        const repEl = document.getElementById('eftRep');
        if (cashEl) cashEl.textContent = Number(cash).toLocaleString();
        if (spentEl) spentEl.textContent = this.formatSpent(spent);
        if (repEl) repEl.textContent = rep.toFixed(2);
    }

    formatSpent(amount) {
        const n = Number(amount) || 0;
        if (n >= 1000000) return (n / 1000000).toFixed(1) + 'M';
        if (n >= 1000) return (n / 1000).toFixed(1) + 'K';
        return n.toLocaleString();
    }
    
    updateLoyaltyDisplay() {
        const loyaltyLevel = Math.max(1, Math.min(4, Number(this.playerData.loyalty_level) || 1));
        const reputation = Math.min(1, Number(this.playerData.reputation) || 0);

        document.querySelectorAll('.loyalty-level, .eft-tier').forEach((el) => {
            const level = parseInt(el.dataset.level || el.dataset.tier || '1', 10);
            el.classList.toggle('active', level <= loyaltyLevel);
        });
        const { nextRep, isMax } = this.getNextRepRequirement();
        const repPercent = nextRep > 0 ? (reputation / nextRep) * 100 : 0;
        const repFillEl = document.getElementById('repFill') || document.querySelector('.eft-rep-fill');
        const repTextEl = document.getElementById('repText') || document.querySelector('.eft-rep-text');
        if (repFillEl) repFillEl.style.width = `${Math.min(repPercent, 100)}%`;
        if (repTextEl) {
            repTextEl.textContent = isMax ? `${reputation.toFixed(2)} (Max)` : `${reputation.toFixed(2)} / ${nextRep.toFixed(2)}`;
        }
    }

    getNextRepRequirement() {
        const trader = window.Traders && window.Traders[this.currentTrader];
        const currentLevel = Math.max(1, Math.min(4, Number(this.playerData.loyalty_level) || 1));
        if (!trader || !trader.loyaltyLevels || currentLevel >= 4) {
            return { nextRep: 1.0, isMax: true };
        }
        const next = trader.loyaltyLevels[currentLevel + 1];
        const nextRep = (next && typeof next.repRequired === 'number' ? next.repRequired : 1.0);
        return { nextRep, isMax: false };
    }
    
    renderTraderList() {
        const container = document.getElementById('traderList');
        if (!container) return;
        container.innerHTML = '';
        const traders = window.Traders || {};
        for (const [traderName, trader] of Object.entries(traders)) {
            const element = this.createTraderElement(traderName, trader);
            container.appendChild(element);
        }
    }
    
    createTraderElement(traderName, trader) {
        const isAllowed = traderName === this.allowedTrader;
        const div = document.createElement('div');
        div.className = `trader-item ${traderName === this.currentTrader ? 'active' : ''} ${!isAllowed ? 'trader-item--disabled' : ''}`;
        div.dataset.trader = traderName;
        const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'gulag_ttraders';
        const portraitSrc = `nui://${res}/html/images/traders/${traderName}.png`;
        div.innerHTML = `
            <div class="trader-icon trader-icon--portrait">
                <img src="${portraitSrc}" alt="${trader.name}" class="trader-sidebar-portrait" onerror="this.style.display='none'; var fb=this.nextElementSibling; if(fb) fb.style.display='flex';">
                <i class="fas fa-store trader-icon-fallback" style="display:none;"></i>
            </div>
            <div class="trader-info">
                <h3>${trader.name}</h3>
                <p>${trader.description}</p>
            </div>
        `;
        if (isAllowed) {
            div.addEventListener('click', () => { this.switchTrader(traderName); });
        }
        return div;
    }
    
    switchTrader(traderName) {
        if (this.allowedTrader && traderName !== this.allowedTrader) return; // only the trader you're at is clickable
        const self = this;
        fetch(`https://${GetParentResourceName()}/getTraderData`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ trader: traderName })
        }).then(resp => resp.json()).then(function(data) {
            if (!data) return;
            self.currentTrader = traderName;
            self.playerData = data.playerData || {};
            self.playerData.total_spent = Number(self.playerData.total_spent) || 0;
            self.playerData.total_sold = Number(self.playerData.total_sold) || 0;
            self.playerData.reputation = Number(self.playerData.reputation) || 0;
            self.playerData.loyalty_level = Math.max(1, Math.min(4, Number(self.playerData.loyalty_level) || 1));
            self.traderItems = data.items || [];
            self.playerInventory = data.inventory || [];
            self.updateTraderInfo();
            self.renderStash();
            document.querySelectorAll('.trader-item').forEach(el => {
                el.classList.toggle('active', el.dataset.trader === traderName);
            });
            self.renderTabContent(self.currentTab);
        }).catch(function() {});
    }
    
    switchTab(tabName) {
        this.currentTab = tabName;
        document.querySelectorAll('.tab-btn, .eft-action-btn').forEach(btn => {
            btn.classList.toggle('active', btn.dataset.tab === tabName);
        });
        const buyGrid = document.getElementById('buyItemsGrid');
        const sellGrid = document.getElementById('sellItemsGrid');
        const questsTab = document.getElementById('questsTab');
        const buySearch = document.getElementById('buySearch');
        const sellSearch = document.getElementById('sellSearch');
        const panelTitle = document.getElementById('eftPanelTitle');
        if (buyGrid) buyGrid.style.display = tabName === 'buy' ? 'grid' : 'none';
        if (sellGrid) sellGrid.style.display = tabName === 'sell' ? 'grid' : 'none';
        if (questsTab) questsTab.style.display = tabName === 'quests' ? 'grid' : 'none';
        if (buySearch) buySearch.style.display = tabName === 'buy' ? 'block' : 'none';
        if (sellSearch) { sellSearch.style.display = tabName === 'sell' ? 'block' : 'none'; }
        if (panelTitle) {
            panelTitle.textContent = tabName === 'sell' ? 'STASH' : tabName === 'quests' ? 'TASKS' : 'SHOWCASE';
        }
        this.renderTabContent(tabName);
    }
    
    renderTabContent(tabName) {
        switch(tabName) {
            case 'buy':
                this.renderBuyItems();
                break;
            case 'sell':
                this.renderSellItems();
                break;
            case 'quests':
                this.renderQuests();
                break;
        }
    }
    
    renderBuyItems() {
        const container = document.getElementById('buyItemsGrid');
        container.innerHTML = '';

        this.traderItems.forEach(item => {
            if (item.buyPrice > 0) {
                const locked = (item.loyaltyLevel || 1) > (this.playerData.loyalty_level || 1);
                const element = this.createItemCard(item, 'buy', locked);
                container.appendChild(element);
            }
        });
    }
    
    renderSellItems() {
        const container = document.getElementById('sellItemsGrid');
        container.innerHTML = '';
        
        this.playerInventory.forEach(item => {
            const element = this.createItemCard(item, 'sell');
            container.appendChild(element);
        });
    }
    
    renderStash() {
        const grid = document.getElementById('eftStashGrid');
        if (!grid) return;
        grid.innerHTML = '';
        (this.playerInventory || []).forEach(item => {
            const div = document.createElement('div');
            div.className = 'item-card item-card--stash';
            const imgSrc = this.getItemImageSrc(item.name);
            div.innerHTML = `
                <div class="item-image-wrap">
                    ${imgSrc ? `<img class="item-image" src="${imgSrc}" alt="">` : '<span class="item-image-placeholder"><i class="fas fa-box"></i></span>'}
                </div>
                <span class="item-name">${item.label || item.name}</span>
                <span class="item-price">×${item.amount || 1}</span>
            `;
            grid.appendChild(div);
        });
    }
    
    getItemImageSrc(itemName) {
        if (!this.itemImagePath || !itemName) return '';
        const name = this.itemImageLowerCase ? (itemName || '').toLowerCase() : (itemName || '');
        return this.itemImagePath.replace('%s', name);
    }

    createItemCard(item, type, locked) {
        locked = locked === true;
        const div = document.createElement('div');
        div.className = 'item-card' + (locked ? ' item-card--locked' : '');
        div.dataset.item = item.name;

        const imgSrc = this.getItemImageSrc(item.name);
        const imgHtml = imgSrc
            ? `<div class="item-image-wrap"><img class="item-image" src="${imgSrc}" alt="" onerror="this.style.display='none'; this.nextElementSibling && (this.nextElementSibling.style.display='flex');"><span class="item-image-placeholder" style="display:none;"><i class="fas fa-box"></i></span></div>`
            : '';

        let content = '';

        if (type === 'buy') {
            const reqLevel = item.loyaltyLevel || 1;
            const lockBadge = locked ? `<span class="item-card__lock"><i class="fas fa-lock"></i>${reqLevel}</span>` : '';
            const actionHtml = locked
                ? `<div class="item-locked">LL${reqLevel}</div>`
                : `<div class="item-actions">
                    <button class="btn btn-buy" data-action="buy">BUY</button>
                   </div>`;
            content = `
                ${lockBadge}
                ${imgHtml}
                <div class="item-header">
                    <span class="item-name">${item.label || item.name}</span>
                    <span class="item-loyalty">${reqLevel}</span>
                </div>
                <div class="item-price">$${item.buyPrice.toLocaleString()}</div>
                ${item.stock !== undefined ?
                    `<div class="item-stock">Stock: ${item.stock}/${item.maxStock || '∞'}</div>` :
                    ''
                }
                ${actionHtml}
            `;
        } else if (type === 'sell') {
            content = `
                ${imgHtml}
                <div class="item-header">
                    <span class="item-name">${item.label || item.name}</span>
                    <span class="item-amount">${item.amount}x</span>
                </div>
                <div class="item-price">Sell: $${(item.sellPrice || 100).toLocaleString()}</div>
                <div class="item-actions">
                    <button class="btn btn-sell" data-action="sell">SELL</button>
                </div>
            `;
        }

        div.innerHTML = content;

        // Add click events (only for unlocked buy/barter/sell)
        if (!locked) {
            const buttons = div.querySelectorAll('[data-action]');
            buttons.forEach(button => {
                button.addEventListener('click', (e) => {
                    e.stopPropagation();
                    this.handleItemAction(item, button.dataset.action);
                });
            });
        }

        return div;
    }
    
    handleItemAction(item, action) {
        this.currentItem = item;
        this.currentAction = action;
        
        this.openItemModal();
    }
    
    openItemModal() {
        const modal = document.getElementById('itemModal');
        const item = this.currentItem;
        if (!item || (!item.name && !item.item)) {
            this.closeModal();
            return;
        }

        // Update modal content based on action
        document.getElementById('modalItemName').textContent = item.label || item.name || item.item;
        
        if (this.currentAction === 'buy') {
            document.getElementById('modalBuyPrice').textContent = `$${(Number(item.buyPrice) || 0).toLocaleString()}`;
            document.getElementById('modalSellPrice').textContent = `$${(item.sellPrice != null ? Number(item.sellPrice) : 0).toLocaleString() || 'N/A'}`;
            document.getElementById('modalStock').textContent = `${item.stock ?? '∞'}/${item.maxStock ?? '∞'}`;
            document.getElementById('modalLoyalty').textContent = `LL${item.loyaltyLevel || 1}`;
            document.getElementById('modalBuyBtn').style.display = 'block';
            document.getElementById('modalSellBtn').style.display = 'none';
        } else if (this.currentAction === 'sell') {
            document.getElementById('modalBuyPrice').textContent = 'N/A';
            document.getElementById('modalSellPrice').textContent = `$${(item.sellPrice || 100).toLocaleString()}`;
            document.getElementById('modalStock').textContent = 'N/A';
            document.getElementById('modalLoyalty').textContent = 'N/A';
            document.getElementById('modalBuyBtn').style.display = 'none';
            document.getElementById('modalSellBtn').style.display = 'block';
        }
        
        modal.classList.add('active');
    }
    
    closeModal() {
        document.getElementById('itemModal').classList.remove('active');
        this.currentItem = null;
        this.currentAction = null;
    }
    
    buyItem() {
        const quantity = parseInt(document.getElementById('itemQuantity').value, 10);
        const itemName = this.currentItem && (this.currentItem.name || this.currentItem.item);
        if (!itemName || !Number.isFinite(quantity) || quantity < 1) return;

        fetch(`https://${GetParentResourceName()}/buyItem`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                trader: this.currentTrader,
                item: itemName,
                amount: quantity,
                paymentType: 'cash'
            })
        });

        this.closeModal();
    }
    
    sellItem() {
        const quantity = parseInt(document.getElementById('itemQuantity').value, 10);
        const itemName = this.currentItem && (this.currentItem.name || this.currentItem.item);
        if (!itemName || !Number.isFinite(quantity) || quantity < 1) return;

        fetch(`https://${GetParentResourceName()}/sellItem`, {
            method: 'POST',
            headers: {
                'Content-Type': 'application/json'
            },
            body: JSON.stringify({
                trader: this.currentTrader,
                item: itemName,
                amount: quantity
            })
        });

        this.closeModal();
    }
    
    filterItems(tab, searchText) {
        const search = searchText.toLowerCase();
        const containerId = tab === 'buy' ? 'buyItemsGrid' : 'sellItemsGrid';
        const container = document.getElementById(containerId);
        
        const items = container.querySelectorAll('.item-card');
        items.forEach(item => {
            const name = item.querySelector('.item-name').textContent.toLowerCase();
            item.style.display = name.includes(search) ? 'block' : 'none';
        });
    }
    
    renderQuests() {
        const activeEl = document.getElementById('activeQuestsList');
        const availableEl = document.getElementById('availableQuestsList');
        if (!activeEl || !availableEl) return;

        activeEl.innerHTML = '<div class="quest-card"><div class="quest-description">Loading…</div></div>';
        availableEl.innerHTML = '<div class="quest-card"><div class="quest-description">Loading…</div></div>';

        const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'gulag_ttraders';
        const payload = JSON.stringify({ trader: this.currentTrader });

        Promise.all([
            fetch(`https://${res}/getPlayerQuests`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: payload }).then(r => r.json()).catch(() => []),
            fetch(`https://${res}/getAvailableQuests`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: payload }).then(r => r.json()).catch(() => [])
        ]).then(([activeQuests, availableQuests]) => {
            activeQuests = Array.isArray(activeQuests) ? activeQuests : [];
            availableQuests = Array.isArray(availableQuests) ? availableQuests : [];

            if (activeQuests.length === 0) {
                activeEl.innerHTML = `
                    <div class="quest-card">
                        <div class="quest-title">No active quests</div>
                        <div class="quest-description">Accept a quest from the available list</div>
                    </div>
                `;
            } else {
                activeEl.innerHTML = activeQuests.map(q => this.buildQuestCardHtml(q, true)).join('');
            }

            if (availableQuests.length === 0) {
                availableEl.innerHTML = `
                    <div class="quest-card">
                        <div class="quest-title">No available quests</div>
                        <div class="quest-description">Increase loyalty or complete other quests</div>
                    </div>
                `;
            } else {
                availableEl.innerHTML = availableQuests.map(q => this.buildQuestCardHtml(q, false)).join('');
            }

            activeEl.querySelectorAll('.quest-btn-complete').forEach(btn => {
                btn.addEventListener('click', () => this.completeQuest(btn.dataset.questId));
            });
            availableEl.querySelectorAll('.quest-btn-start').forEach(btn => {
                btn.addEventListener('click', () => this.startQuest(btn.dataset.questId));
            });
        });
    }

    formatObjective(obj) {
        if (!obj) return '';
        const amount = obj.amount || 1;
        const name = obj.item || obj.target || 'item';
        if (obj.type === 'collect') return `Collect ${amount}× ${name}`;
        if (obj.type === 'kill') return `Eliminate ${amount}× ${name}`;
        return `${amount}× ${name}`;
    }

    formatRewards(rewards) {
        if (!rewards) return '';
        const parts = [];
        if (rewards.reputation) parts.push(`Rep +${Number(rewards.reputation).toFixed(2)}`);
        if (rewards.money) parts.push(`$${Number(rewards.money).toLocaleString()}`);
        (rewards.items || []).forEach(r => { parts.push(`${r.item || r.name} ×${r.amount || 1}`); });
        return parts.join(' · ') || '—';
    }

    buildQuestCardHtml(quest, isActive) {
        const id = quest.id || quest.questId || '';
        const title = quest.title || 'Quest';
        const desc = quest.description || '';
        const objectives = (quest.objectives || []).map(o => this.formatObjective(o)).join('; ');
        const rewards = this.formatRewards(quest.rewards);
        const btnClass = isActive ? 'quest-btn-complete' : 'quest-btn-start';
        const btnLabel = isActive ? 'Complete' : 'Accept';
        return `
            <div class="quest-card" data-quest-id="${id}">
                <div class="quest-title">${title}</div>
                <div class="quest-description">${desc}</div>
                ${objectives ? `<div class="quest-objectives">${objectives}</div>` : ''}
                <div class="quest-rewards">Rewards: ${rewards}</div>
                <div class="quest-actions">
                    <button type="button" class="btn btn-barter ${btnClass}" data-quest-id="${id}">${btnLabel}</button>
                </div>
            </div>
        `;
    }

    startQuest(questId) {
        if (!questId || !this.currentTrader) return;
        const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'gulag_ttraders';
        fetch(`https://${res}/startQuest`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ questId: questId }) })
            .then(() => { this.renderQuests(); this.showNotification('Quest started', 'success'); })
            .catch(() => this.showNotification('Failed to start quest', 'error'));
    }

    completeQuest(questId) {
        if (!questId || !this.currentTrader) return;
        const res = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'gulag_ttraders';
        fetch(`https://${res}/completeQuest`, { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ questId: questId }) })
            .then(() => { this.renderQuests(); this.showNotification('Quest completed!', 'success'); })
            .catch(() => this.showNotification('Failed to complete quest', 'error'));
    }
    
    updateTraderData(data) {
        if (!data) return;
        const pd = data.playerData;
        if (pd) {
            this.playerData = Object.assign({}, this.playerData, pd);
            this.playerData.total_spent = Number(this.playerData.total_spent) || 0;
            this.playerData.total_sold = Number(this.playerData.total_sold) || 0;
            this.playerData.reputation = Number(this.playerData.reputation) || 0;
            this.playerData.loyalty_level = Math.max(1, Math.min(4, Number(this.playerData.loyalty_level) || 1));
            if (pd.money) this.playerData.money = pd.money;
        }
        if (pd && pd.items && Array.isArray(pd.items)) {
            this.traderItems = pd.items;
            this.renderTabContent(this.currentTab);
        }
        this.updateTraderInfo();
    }
    
    refreshInventory() {
        const self = this;
        fetch(`https://${GetParentResourceName()}/getPlayerInventory`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({})
        }).then(resp => resp.json()).then(function(inventory) {
            self.playerInventory = Array.isArray(inventory) ? inventory : [];
            self.renderStash();
            if (self.currentTab === 'sell') self.renderSellItems();
        }).catch(function() {});
    }

    showNotification(message, type, isTransaction) {
        if (!message) return;
        if (isTransaction) this.playTransactionSound();
        this.showSimpleNotify(message, type || 'info');
    }

    showSimpleNotify(message, type) {
        const el = document.getElementById('notify-simple');
        if (!el) return;
        el.textContent = message;
        el.className = 'notify-simple show ' + (type || 'info');
        clearTimeout(this._simpleNotifyTimer);
        this._simpleNotifyTimer = setTimeout(() => el.classList.remove('show'), 5000);
    }

    playTransactionSound() {
        try {
            const ctx = new (window.AudioContext || window.webkitAudioContext)();
            const osc = ctx.createOscillator();
            const gain = ctx.createGain();
            osc.connect(gain);
            gain.connect(ctx.destination);
            osc.frequency.setValueAtTime(523.25, ctx.currentTime);
            osc.frequency.setValueAtTime(659.25, ctx.currentTime + 0.08);
            osc.frequency.setValueAtTime(783.99, ctx.currentTime + 0.16);
            gain.gain.setValueAtTime(0.15, ctx.currentTime);
            gain.gain.exponentialRampToValueAtTime(0.01, ctx.currentTime + 0.25);
            osc.start(ctx.currentTime);
            osc.stop(ctx.currentTime + 0.25);
        } catch (e) {}
    }
}

// Initialize when page loads
document.addEventListener('DOMContentLoaded', () => {
    window.TraderSystem = new TraderSystem();

    // Close with Escape key
    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') {
            const container = document.getElementById('trader-container');
            if (container && container.style.display === 'flex') {
                window.TraderSystem.closeTraderUI();
            }
        }
    });
});

// Traders populated by Lua when opening menu
window.Traders = {};