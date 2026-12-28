# Portal+ pages

`src/components`, `src/content.css` and `src/data` come from
[AIUB Portal+](https://github.com/mdrijoanmaruf/AIUB-Plus-Extenstion) by mdrijoanmaruf, version 3.6.3
(commit 6a028d9). Its README states the MIT licence, but the repository has no licence file.
Ask the author to add one before publishing AIUB One in a store.

Left out: the CAPTCHA solver, its text recognition files, the popup and the options page.

Changed, each marked or listed here:

- `shared/Navbar.jsx`: the bar grows on phones and the portal's menu button keeps working,
  and the app may hide the bar. The
  notices list links to aiub.edu, because a portal page may not read another site.
- `shared/Sidebar.jsx`: room around the menu on phones.
- `academic/AcademicRegistration.jsx`, `grade/*.jsx`: fewer columns on phones.
- `academic/AcademicRegistration.jsx`, `content/OfferedCoursesFilter.jsx`: the routine picture is
  handed over as a file the app can save.

`src/entry.js` picks the pages for an address, `src/shim.js` stands in for the browser extension API
and `src/phone.css` adds a few rules for phones.

## Build

    npm install --ignore-scripts
    npm run build

This writes `assets/portal_plus/portal_plus.js`, which is shipped with the app.
