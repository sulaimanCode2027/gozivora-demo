import { startServer } from '@gozivora/shared/server';

// Pages listed here are public and may be cached by Cloudflare.
export const reqHandler = startServer(import.meta.url, ['/']);
