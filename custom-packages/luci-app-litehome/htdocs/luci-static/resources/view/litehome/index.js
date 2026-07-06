'use strict';
'require view';
'require rpc';

var callSystemBoard = rpc.declare({
	object: 'system',
	method: 'board',
	expect: { '': {} }
});

var callSystemInfo = rpc.declare({
	object: 'system',
	method: 'info',
	expect: { '': {} }
});

var callNetworkInterfaceDump = rpc.declare({
	object: 'network.interface',
	method: 'dump',
	expect: { interface: [] }
});

function ensureStylesheet() {
	if (document.getElementById('litehome-style'))
		return;

	var link = document.createElement('link');
	link.id = 'litehome-style';
	link.rel = 'stylesheet';
	link.href = L.resource('litehome/litehome.css');
	document.head.appendChild(link);
}

function formatBytes(value) {
	return (value != null && value >= 0) ? '%1024.1mB'.format(value) : '-';
}

function formatUptime(seconds) {
	return seconds ? '%t'.format(seconds) : '-';
}

function formatLoad(load) {
	if (!Array.isArray(load) || load.length < 3)
		return '-';

	return '%.2f / %.2f / %.2f'.format(
		load[0] / 65535.0,
		load[1] / 65535.0,
		load[2] / 65535.0
	);
}

function findInterface(interfaces, name) {
	for (var i = 0; i < interfaces.length; i++)
		if (interfaces[i] && interfaces[i].interface === name)
			return interfaces[i];

	return null;
}

function hasDefaultRoute(iface) {
	var routes = iface && Array.isArray(iface.route) ? iface.route : [];

	for (var i = 0; i < routes.length; i++) {
		var route = routes[i] || {};
		if ((route.target === '0.0.0.0' && Number(route.mask) === 0) ||
		    route.target === '0.0.0.0/0')
			return true;
	}

	return false;
}

function findWan(interfaces) {
	var named = findInterface(interfaces, 'wan');
	if (named)
		return named;

	for (var i = 0; i < interfaces.length; i++)
		if (hasDefaultRoute(interfaces[i]))
			return interfaces[i];

	return null;
}

function firstIPv4(iface) {
	var list = iface && Array.isArray(iface['ipv4-address']) ? iface['ipv4-address'] : [];
	if (!list.length)
		return '-';

	var item = list[0] || {};
	if (!item.address)
		return '-';

	return item.address + ((item.mask != null) ? '/' + item.mask : '');
}

function gateway(iface) {
	var routes = iface && Array.isArray(iface.route) ? iface.route : [];

	for (var i = 0; i < routes.length; i++) {
		var route = routes[i] || {};
		if (((route.target === '0.0.0.0' && Number(route.mask) === 0) ||
		     route.target === '0.0.0.0/0') && route.nexthop)
			return route.nexthop;
	}

	return '-';
}

function dnsServers(iface) {
	var dns = iface && Array.isArray(iface['dns-server']) ? iface['dns-server'] : [];
	return dns.length ? dns.join(', ') : '-';
}

function valueRow(label, value) {
	return E('div', { 'class': 'litehome-row' }, [
		E('span', { 'class': 'litehome-label' }, label),
		E('span', { 'class': 'litehome-value' }, value != null ? String(value) : '-')
	]);
}

function badge(up) {
	return E('span', {
		'class': 'litehome-badge ' + (up ? 'is-up' : 'is-down')
	}, up ? '在线' : '离线');
}

function progress(label, percent, detail) {
	var safe = Math.max(0, Math.min(100, Number(percent) || 0));

	return E('div', { 'class': 'litehome-progress-block' }, [
		E('div', { 'class': 'litehome-progress-head' }, [
			E('span', {}, label),
			E('span', {}, detail)
		]),
		E('div', { 'class': 'litehome-progress-track' },
			E('div', {
				'class': 'litehome-progress-value',
				'style': 'width: %.1f%%'.format(safe)
			})
		)
	]);
}

function card(title, subtitle, body, extraClass) {
	return E('section', {
		'class': 'litehome-card' + (extraClass ? ' ' + extraClass : '')
	}, [
		E('div', { 'class': 'litehome-card-head' }, [
			E('div', {}, [
				E('h3', {}, title),
				E('p', {}, subtitle)
			])
		]),
		E('div', { 'class': 'litehome-card-body' }, body)
	]);
}

function quickLink(title, description, url, icon) {
	return E('a', {
		'class': 'litehome-quick-link',
		'href': url
	}, [
		E('span', { 'class': 'litehome-quick-icon' }, icon),
		E('span', { 'class': 'litehome-quick-copy' }, [
			E('strong', {}, title),
			E('small', {}, description)
		])
	]);
}

return view.extend({
	load: function() {
		return Promise.all([
			L.resolveDefault(callSystemBoard(), {}),
			L.resolveDefault(callSystemInfo(), {}),
			L.resolveDefault(callNetworkInterfaceDump(), [])
		]);
	},

	render: function(data) {
		ensureStylesheet();

		var board = data[0] || {};
		var info = data[1] || {};
		var interfaces = Array.isArray(data[2]) ? data[2] : [];
		var release = board.release || {};
		var memory = info.memory || {};
		var wan = findWan(interfaces);
		var lan = findInterface(interfaces, 'lan');
		var total = Number(memory.total) || 0;
		var available = (memory.available != null)
			? Number(memory.available)
			: (Number(memory.free) || 0) + (Number(memory.buffered) || 0) + (Number(memory.cached) || 0);
		var used = Math.max(0, total - available);
		var memoryPercent = total ? (used * 100 / total) : 0;

		return E('div', { 'class': 'litehome-page' }, [
			E('section', { 'class': 'litehome-hero' }, [
				E('div', { 'class': 'litehome-hero-copy' }, [
					E('span', { 'class': 'litehome-kicker' }, 'RAX3000M · ImmortalWrt'),
					E('h2', {}, '轻量控制中心'),
					E('p', {}, '只读取系统现有状态，不启动额外后台服务。')
				]),
				E('div', { 'class': 'litehome-hero-status' }, [
					badge(!!(wan && wan.up)),
					E('span', {}, board.hostname || 'ImmortalWrt')
				])
			]),

			E('div', { 'class': 'litehome-grid' }, [
				card('系统信息', '设备与固件状态', [
					valueRow('设备型号', board.model || '-'),
					valueRow('固件版本', release.description || '-'),
					valueRow('内核版本', board.kernel || '-'),
					valueRow('运行时间', formatUptime(info.uptime)),
					valueRow('系统负载', formatLoad(info.load))
				]),

				card('外网状态', 'WAN 与上游连接', [
					valueRow('接口状态', wan ? (wan.up ? '已连接' : '未连接') : '未检测到'),
					valueRow('协议', wan && wan.proto ? wan.proto.toUpperCase() : '-'),
					valueRow('IPv4 地址', firstIPv4(wan)),
					valueRow('默认网关', gateway(wan)),
					valueRow('DNS', dnsServers(wan))
				]),

				card('局域网状态', 'LAN 与管理入口', [
					valueRow('接口状态', lan ? (lan.up ? '已启用' : '未启用') : '未检测到'),
					valueRow('IPv4 地址', firstIPv4(lan)),
					valueRow('逻辑接口', lan && lan.interface ? lan.interface : '-'),
					valueRow('设备', lan && (lan.l3_device || lan.device) ? (lan.l3_device || lan.device) : '-')
				]),

				card('资源占用', '无额外采集进程', [
					progress('内存', memoryPercent,
						'%s / %s'.format(formatBytes(used), formatBytes(total))),
					valueRow('空闲内存', formatBytes(available)),
					valueRow('1 分钟负载', Array.isArray(info.load) ? (info.load[0] / 65535.0).toFixed(2) : '-')
				])
			]),

			card('快捷入口', '常用管理功能', [
				E('div', { 'class': 'litehome-quick-grid' }, [
					quickLink('网络接口', 'WAN / LAN 配置', L.url('admin', 'network', 'network'), '↔'),
					quickLink('无线网络', 'Wi-Fi 与射频设置', L.url('admin', 'network', 'wireless'), '⌁'),
					quickLink('防火墙', '区域与流量规则', L.url('admin', 'network', 'firewall'), '◈'),
					quickLink('终端', '浏览器命令行', L.url('admin', 'system', 'ttyd'), '>_'),
					quickLink('OpenClash', '代理前端管理', L.url('admin', 'services', 'openclash'), 'OC'),
					quickLink('Nikki', 'Mihomo 前端管理', L.url('admin', 'services', 'nikki'), 'NK'),
					quickLink('系统升级', '备份与刷写固件', L.url('admin', 'system', 'flash'), '↑'),
					quickLink('系统状态', '查看标准状态页', L.url('admin', 'status', 'overview'), '◎')
				])
			], 'litehome-wide')
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
