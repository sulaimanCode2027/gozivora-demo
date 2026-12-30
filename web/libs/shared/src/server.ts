import { AngularNodeAppEngine, createNodeRequestHandler, isMainModule, writeResponseToNodeResponse } from '@angular/ssr/node';
import express from 'express';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

/** Express server shared by the two server-rendered apps (customer and seller). */
export function startServer(moduleUrl: string, publicPages: string[]) {
  const app = express();
  const engine = new AngularNodeAppEngine();
  const browserFolder = resolve(dirname(fileURLToPath(moduleUrl)), '../browser');

  // 1. Static files. Only names with a content hash may be cached for a year.
  app.use(express.static(browserFolder, {
    index: false,
    setHeaders: (res, path) => res.setHeader('Cache-Control',
      /-[\w-]{8}\.(js|css)$/.test(path) ? 'public, max-age=31536000, immutable' : 'public, max-age=300'),
  }));

  // 2. Public pages: Cloudflare keeps them for 60 seconds. Every other page is never cached.
  app.use((req, res, next) => {
    res.setHeader('Cache-Control', publicPages.includes(req.path)
      ? 'public, max-age=0, s-maxage=60, stale-while-revalidate=300'
      : 'private, no-store');
    next();
  });

  app.use((req, res, next) => {
    engine.handle(req)
      .then((response) => (response ? writeResponseToNodeResponse(response, res) : next()))
      .catch(next);
  });

  if (isMainModule(moduleUrl)) {
    const port = process.env['PORT'] ?? 4000;
    app.listen(port, () => console.log(`Listening on port ${port}`));
  }
  return createNodeRequestHandler(app);
}
