// The parts of the browser extension API that the pages below use.
import courses from './data/CSE.json';
import icon from './data/icon48.png';

const files = {
  'Academic/CSE.json': `data:application/json,${encodeURIComponent(JSON.stringify(courses))}`,
  'logo/icon48.png': icon,
};

export const chrome = {
  storage: {
    sync: { get: (defaults, done) => done(defaults) },
    onChanged: { addListener() {} },
  },
  runtime: { getURL: (path) => files[path] ?? '' },
};
