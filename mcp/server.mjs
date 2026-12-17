import { registerHooks } from 'node:module';
import { fileURLToPath } from 'node:url';
import { build } from 'esbuild';
import { serveStdio } from '@modelcontextprotocol/server/stdio';
import pkg from '../packages/cli/package.json' with { type: 'json' };

const { outputFiles } = await build({
	absWorkingDir: fileURLToPath(new URL('../packages/cli/', import.meta.url)),
	entryPoints: ['src/mcp.ts'],
	bundle: true,
	write: false,
	platform: 'node',
	format: 'esm',
	external: Object.keys(pkg.dependencies),
	define: { __VERSION__: JSON.stringify(pkg.version) },
});

// Load the in-memory bundle from this package so Node resolves its external dependencies here.
const entryUrl = new URL('mcp.generated.mjs', import.meta.url).href;
const hooks = registerHooks({
	resolve: (specifier, context, next) => specifier === entryUrl
		? { url: entryUrl, shortCircuit: true }
		: next(specifier, context),
	load: (url, context, next) => url === entryUrl
		? { format: 'module', source: outputFiles[0].text, shortCircuit: true }
		: next(url, context),
});

try {
	const { createMcpServer } = await import(entryUrl);
	serveStdio(createMcpServer);
} finally {
	hooks.deregister();
}
