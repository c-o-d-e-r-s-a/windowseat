// The page works without this file. It adds the moving view, "Next view" and "Pause".
(function () {
  var hero = document.querySelector('.hero');
  var glass = hero.querySelector('.glass');
  var pillar = hero.querySelector('.pillar');
  var scenes = Array.from(glass.querySelectorAll('.scene'));
  var pauseButton = hero.querySelector('.pause');
  var lessMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  var current = 0;
  var playing = false;
  var timer;

  function setPlaying(on) {
    playing = on;
    hero.classList.toggle('playing', on);
    pauseButton.textContent = on ? 'Pause' : 'Play';
    clearInterval(timer);
    if (on) { timer = setInterval(showNext, 12000); }
  }

  function showNext() {
    var before = scenes[current];
    current = (current + 1) % scenes.length;
    var after = scenes[current];
    scenes.forEach(function (scene) { scene.classList.remove('on', 'was'); });
    before.classList.add('was');
    after.classList.add('on');
    hero.dataset.view = after.dataset.name;
    if (lessMotion.matches) { return; }
    // A dark pillar passes the window, as on a train, and the new view follows its middle.
    var timing = { duration: 1000, easing: 'cubic-bezier(.6, 0, .3, 1)' };
    pillar.animate([{ left: '100%' }, { left: '-30%' }], timing);
    after.animate([{ clipPath: 'inset(0 0 0 115%)' }, { clipPath: 'inset(0 0 0 -15%)' }], timing);
  }

  hero.querySelector('.next').addEventListener('click', function () {
    showNext();
    setPlaying(playing);
  });
  pauseButton.addEventListener('click', function () { setPlaying(!playing); });
  lessMotion.addEventListener('change', function () { setPlaying(!lessMotion.matches); });

  hero.querySelector('.controls').hidden = false;
  setPlaying(!lessMotion.matches);
})();

(function () {
  var play = document.querySelector('.trailer .play');
  if (!play) { return; }
  play.addEventListener('click', function () {
    var embed = play.getAttribute('data-embed');
    if (!embed) { return; }
    var frame = document.createElement('iframe');
    frame.setAttribute('title', 'WindowSeat trailer');
    frame.setAttribute('allow', 'accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share');
    frame.setAttribute('allowfullscreen', '');
    frame.setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
    frame.setAttribute('src', embed + (embed.indexOf('?') >= 0 ? '&' : '?') + 'autoplay=1');
    var player = play.parentNode;
    player.classList.add('playing');
    player.replaceChild(frame, play);
  });
})();
