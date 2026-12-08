import '@testing-library/jest-dom/vitest';
import { vi } from 'vitest';

// Provide Jest-compatible naming for existing tests during migration.
globalThis.jest = vi;
