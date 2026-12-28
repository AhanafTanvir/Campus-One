// Runs the AIUB Portal+ pages by mdrijoanmaruf inside AIUB One, each on the
// addresses its manifest lists. The CAPTCHA solver is left out on purpose.
import css from './content.css';

const PAGES = [
  [/^\/student\/?$|^\/student\/home\//, () => {
    require('./components/home/Intro.jsx');
    require('./components/home/ClassSchedule.jsx');
    require('./components/home/HomeRegistration.jsx');
  }],
  [/^\/student\/section\/offered/, () => require('./components/content/OfferedFilters.jsx')],
  [/^\/student\/course\/?$/, () => require('./components/academic/CourseAndResults.jsx')],
  [/^\/student\/registration\/?$/, () => require('./components/academic/AcademicRegistration.jsx')],
  [/^\/student\/curriculum/, () => require('./components/academic/MkCurriculumn.jsx')],
  [/^\/student\/accounts/, () => require('./components/academic/Financials.jsx')],
  [/^\/student\/adrop\/dropapplication/, () => require('./components/academic/DropApplication.jsx')],
  [/^\/student\/examroutineschedule/, () => require('./components/academic/ExamRoutine.jsx')],
  [/^\/student\/gradereport\/bycurriculum/, () => require('./components/grade/by_carriculum.jsx')],
  [/^\/student\/gradereport\/bysemester/, () => require('./components/grade/by_semester.jsx')],
  [/^\/student\/credential\/changepassword/, () => require('./components/credential/ChangePassword.jsx')],
  [/^\/student\/home\/profile/, () => require('./components/content/ProfileContent.jsx')],
  [/^\/student\/payment\/list/, () => require('./components/academic/OnlinePaymentHistory.jsx')],
];

// One broken page must not stop the others, or the portal itself.
function attempt(run) {
  try { run(); } catch (error) { console.error('[Portal+]', error); }
}

function start() {
  const path = location.pathname.toLowerCase();
  const pages = PAGES.filter(([address]) => address.test(path));
  const style = document.createElement('style');
  style.id = 'portal-plus-style';
  style.textContent = css;
  document.head.appendChild(style);
  // Turns the app's own page style off where these pages bring theirs.
  if (pages.length) document.documentElement.setAttribute('data-portal-plus', '');
  attempt(() => require('./components/shared/contentBridge.jsx'));
  attempt(() => require('./components/shared/Sidebar.jsx'));
  attempt(() => require('./components/shared/Navbar.jsx'));
  for (const [, run] of pages) attempt(run);
}

if (!window.__portalPlus && /^\/student(\/|$)/i.test(location.pathname)) {
  window.__portalPlus = true;
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', start);
  else start();
}
