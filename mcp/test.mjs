import assert from 'node:assert/strict';
import { spawn } from 'node:child_process';
import { once } from 'node:events';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { createInterface } from 'node:readline';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';

// Use only Node built-ins so the minimal installation can test its own stdio endpoint.
test('MCP from source without a CLI or editor build', { timeout: 20000 }, async (t) => {
	const guides = createServer((req, res) => {
		if (req.url === '/learn/guides.json') return res.end('[{"slug":"intro"}]');
		if (req.url === '/learn/intro.md') return res.end('# Guide');
		res.writeHead(404).end();
	});
	guides.listen(0, '127.0.0.1');
	await once(guides, 'listening');
	t.after(() => guides.close());
	const site = 'http://127.0.0.1:' + guides.address().port;
	const child = spawn(process.execPath, [fileURLToPath(new URL('server.mjs', import.meta.url))], {
		cwd: tmpdir(),
		env: { ...process.env, BEHAVIORTREES_SITE: site },
		stdio: ['pipe', 'pipe', 'inherit'],
	});
	t.after(() => child.kill());
	const lines = createInterface({ input: child.stdout })[Symbol.asyncIterator]();
	let id = 0;
	const send = message => child.stdin.write(JSON.stringify({ jsonrpc: '2.0', ...message }) + '\n');
	async function request(method, params) {
		send({ id: ++id, method, params });
		const reply = await lines.next();
		assert.ok(!reply.done, 'MCP server exited before replying to ' + method);
		const message = JSON.parse(reply.value);
		assert.equal(message.id, id);
		assert.ok(!message.error, JSON.stringify(message.error));
		return message.result;
	}
	async function call(name, args = {}) {
		const result = await request('tools/call', { name, arguments: args });
		assert.ok(!result.isError, result.content[0].text);
		return result.content[0].text;
	}

	const hello = await request('initialize', {
		protocolVersion: '2025-11-25', capabilities: {}, clientInfo: { name: 'stdio-test', version: '1' },
	});
	assert.equal(hello.serverInfo.name, 'behaviortrees');
	send({ method: 'notifications/initialized' });
	const { tools } = await request('tools/list', {});
	assert.deepEqual(tools.map(tool => tool.name).sort(), [
		'convert_tree', 'create_editor_link', 'get_example', 'list_node_types', 'read_guide', 'validate_tree',
	]);
	await t.test('node catalog and examples', async () => {
		assert.ok(JSON.parse(await call('list_node_types')).some(node => node.name === 'Sequence'));
		assert.ok(JSON.parse(await call('get_example')).some(tree => tree.id === 'enemy-patrol'));
	});
	const tree = JSON.parse(await call('get_example', { id: 'open-the-door' }));
	await t.test('validation and editor links', async () => {
		assert.equal(JSON.parse(await call('validate_tree', { tree })).valid, true);
		const bad = { title: 'broken', root: 'a', nodes: { a: { name: 'Sequence', children: ['missing'] } } };
		assert.equal(JSON.parse(await call('validate_tree', { tree: bad })).valid, false);
		assert.ok(JSON.parse(await call('create_editor_link', { tree })).url.startsWith(site + '/editor#tree='));
	});
	await t.test('BehaviorTree.CPP export and import', async () => {
		assert.match(await call('convert_tree', { tree, to: 'btcpp-v4' }), /BTCPP_format="4"/);
		assert.match(await call('convert_tree', { tree, to: 'btcpp-v3' }), /<BehaviorTree/);
		const xml = '<root BTCPP_format="4"><BehaviorTree ID="Test"><AlwaysSuccess/></BehaviorTree></root>';
		assert.match(await call('convert_tree', { tree: xml, to: 'behavior3' }), /"nodes"/);
	});
	await t.test('guide index and Markdown via local HTTP', async () => {
		assert.deepEqual(JSON.parse(await call('read_guide')), [{ slug: 'intro' }]);
		assert.equal(await call('read_guide', { slug: 'intro' }), '# Guide');
	});
});
