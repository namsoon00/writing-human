import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {mkdtempSync, rmSync, readFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import worker, {validLibrary} from './index.mjs';

class SQLiteD1 {
  constructor(file) { this.db = new DatabaseSync(file); }
  prepare(sql) { return {bind: (...args) => ({first: async () => this.db.prepare(sql).get(...args) ?? null})}; }
  close() { this.db.close(); }
}
const origin = 'https://writing-human.test';
const empty = () => ({version: 1, books: [], records: [], pages: [], activePageId: null, writing: false, style: {paperIndex: 0, penIndex: 0, fontIndex: 1, guides: false, favoriteBookIds: []}});
const request = (user, method='GET', data, path='/api/sync/library', originHeader=origin) => new Request(origin+path, {method, headers: {...(user ? {'oai-authenticated-user-id': user} : {}), origin: originHeader, 'content-type': 'application/json', 'x-writing-human-sync': '1', 'x-writing-human-account': user ?? ''}, ...(data ? {body: JSON.stringify(data)} : {})});

test('The private Demian assets require a signed-in reader', async () => {
  const path = '/assets/assets/native_catalog/demian/ko.json';
  const assets = {fetch: async () => new Response('edition', {
    headers: {'content-type': 'application/json', 'cache-control': 'public'},
  })};

  const anonymous = await worker.fetch(request(null, 'GET', null, path), {ASSETS: assets});
  assert.equal(anonymous.status, 401);
  const signedIn = await worker.fetch(request('owner', 'GET', null, path), {ASSETS: assets});
  assert.equal(signedIn.status, 200);
  assert.equal(signedIn.headers.get('cache-control'), 'private, no-store');
  assert.equal(await signedIn.text(), 'edition');
});

test('Imported note photographs preserve crop regions without requiring a source', () => {
  const library = empty();
  library.records = [{id: 'record', bookId: null, title: '', source: ''}];
  const page = {id: 'page', recordId: 'record', number: 1, text: '', base: 0, extent: 0, scroll: 0,
    notebookPhoto: {photoId: 'a'.repeat(64), clips: [[.1, .2, .3, .4], [.5, .6, .8, .9]]}};
  library.pages = [page];
  assert.equal(validLibrary(library), true);
  page.notebookPhoto.clips = [];
  assert.equal(validLibrary(library), true);
  page.notebookPhoto.clips = [[.3, .2, .1, .4]];
  assert.equal(validLibrary(library), false);
  page.notebookPhoto.clips = [[.1, .2, .3, 1.2]];
  assert.equal(validLibrary(library), false);
  page.notebookPhoto = {photoId: 'invalid'};
  assert.equal(validLibrary(library), false);
});

test('Book writing tools accept partial settings and reject invalid values', () => {
  const library = empty();
  const book = {id: 'book', title: '필사 노트', author: ''};
  library.books = [book];
  assert.equal(validLibrary(library), true);
  for (const tools of [{}, {guides: false}, {pen: 'gel', color: 2, typeface: 3, fontSize: 27}]) {
    book.writingTools = tools;
    assert.equal(validLibrary(library), true);
  }
  for (const tools of [null, {fontSize: 31}, {color: 3}, {typeface: -1}, {guides: 'on'}, {pen: 'unknown'}]) {
    book.writingTools = tools;
    assert.equal(validLibrary(library), false);
  }
});

test('Book positions must reference a page in the same book', () => {
  const library = empty();
  library.books = [{id: 'a', title: '첫 책', author: ''}, {id: 'b', title: '둘째 책', author: ''}];
  library.records = [{id: 'r', bookId: 'a', title: '필사', source: ''}];
  library.pages = [{id: 'p', recordId: 'r', number: 1, text: '', base: 0, extent: 0, scroll: 0}];
  assert.equal(validLibrary(library), true);
  assert.equal(validLibrary({...library, bookPositions: {a: 'p'}}), true);
  for (const bookPositions of [{b: 'p'}, {a: 'missing'}, {missing: 'p'}, null, []]) {
    assert.equal(validLibrary({...library, bookPositions}), false);
  }
});

test('Trash snapshots retain page data without permitting a trashed active position', () => {
  const library = empty();
  library.records = [{id: 'r', bookId: null, title: '필사', source: ''}];
  const page = {id: 'trashed', recordId: 'r', number: 2, text: '문장', base: 0, extent: 2, scroll: 0};
  library.trashedPages = [page];
  assert.equal(validLibrary(library), true);
  assert.equal(validLibrary({...library, activePageId: page.id}), false);
  assert.equal(validLibrary({...library, pages: [page]}), false);
  assert.equal(validLibrary({...library, purgedPageIds: [page.id]}), false);
  assert.equal(validLibrary({...library, trashedPages: [], purgedPageIds: [page.id]}), true);
});

test('Source paragraph is optional and accepts a nonnegative integer', () => {
  const library = empty();
  const record = {id: 'r', bookId: null, title: '필사', source: '첫째\n\n둘째'};
  library.records = [record];
  assert.equal(validLibrary(library), true);
  record.sourceParagraph = 1;
  assert.equal(validLibrary(library), true);
  for (const value of [-1, 1.5, '1', null]) {
    record.sourceParagraph = value;
    assert.equal(validLibrary(library), false);
  }
});

test('Photo and URL captures can sync independently of transcription', () => {
  const library = empty();
  const photo = {
    id: 'image', text: '', citation: '책 · 72쪽',
    photoId: 'a'.repeat(64), photoRegion: [.1, .2, .8, .9],
  };
  const link = {id: 'link', text: '', citation: 'https://example.com/reading'};
  const record = {id: 'r', bookId: null, title: '필사', source: '', originals: [photo, link]};
  library.records = [record];
  library.pages = [{
    id: 'p', recordId: 'r', number: 1, text: '필사', base: 0, extent: 0, scroll: 0,
    referenceOnly: true, originalCitations: ['이전 판본 · 72쪽'],
  }];
  assert.equal(validLibrary(library), true);
  photo.photoRegion = [.8, .2, .1, .9];
  assert.equal(validLibrary(library), false);
  delete photo.photoRegion;
  link.citation = '출처만 입력';
  assert.equal(validLibrary(library), false);
  record.originals = [];
  library.pages[0].originalSlip = photo;
  assert.equal(validLibrary(library), true);
  library.pages[0].originalSlip = {...photo, photoId: 'invalid'};
  assert.equal(validLibrary(library), false);
});

test('Registered originals round-trip in book and record snapshots', () => {
  const library = empty();
  const original = {id: 'o', text: '옮겨 적는 원문', citation: '책 · 12쪽', reflection: {text: '연필 메모', mark: {start: 0, end: 2}}};
  const book = {id: 'b', title: '책', author: '', originals: [original]};
  const record = {id: 'r', bookId: null, title: '필사', source: '', originals: [original]};
  library.books = [book];
  library.records = [record];
  assert.equal(validLibrary(JSON.parse(JSON.stringify(library))), true);
  const pageOriginal = {...original, photoId: 'a'.repeat(64), isFullPage: true, writingRange: {start: 0, end: 5}, photoLines: [[0, 5, 100, 100, 1000, 1000]]};
  book.originals = [pageOriginal];
  assert.equal(validLibrary(JSON.parse(JSON.stringify(library))), true);
  for (const fields of [
    {photoId: 'not-a-hash'},
    {isFullPage: false},
    {writingRange: {start: 0, end: 100}},
    {photoLines: [[0, 5, 100, 100, 10001, 1000]]},
    {photoLines: [[0, 5, 100, 100, 1000, 1000], [3, 5, 100, 1100, 1000, 2000]]},
  ]) {
    book.originals = [{...pageOriginal, ...fields}];
    assert.equal(validLibrary(library), false);
  }
  book.originals = [original];
  assert.equal(validLibrary({...library, books: [{...book, originals: [{...original, reflection: {text: '연필 메모', mark: {start: 0, end: 100}}}]}]}), false);
  for (const bad of [null, [original, original], [{...original, text: ' '}], [{...original, citation: '가'.repeat(501)}]]) {
    book.originals = bad;
    assert.equal(validLibrary(library), false);
    book.originals = [original];
    record.originals = bad;
    assert.equal(validLibrary(library), false);
    record.originals = [original];
  }
});

test('Bookplate, date and pencil marks remain optional and reject malformed values', () => {
  const library = empty();
  library.books = [{id:'b',title:'책',author:'',owner:'필명'}];
  library.records = [{id:'r',bookId:'b',title:'필사',source:''}];
  library.pages = [{id:'p',recordId:'r',number:1,text:'한글 문장',base:0,extent:2,scroll:0,writtenOn:'2026-11-10',pencilMarks:[{start:0,end:2}]}];
  assert.equal(validLibrary(library), true);
  library.pages[0].pencilMarks[0].end = 999;
  assert.equal(validLibrary(library), false);
  library.pages[0].pencilMarks = [];
  library.pages[0].writtenOn = '2026-02-30';
  assert.equal(validLibrary(library), false);
  delete library.pages[0].writtenOn; delete library.pages[0].pencilMarks;
  delete library.books[0].owner;
  assert.equal(validLibrary(library), true);
});

test('Book index labels are optional text and reject damaged values', () => {
  const library = empty();
  library.books = [{id:'b',title:'책',author:'',indexLabel:'다시 읽기'}];
  assert.equal(validLibrary(library),true);
  for (const value of [null, 12, '가'.repeat(81)]) {
    library.books[0].indexLabel=value; assert.equal(validLibrary(library),false);
  }
  delete library.books[0].indexLabel; assert.equal(validLibrary(library),true);
});

test('Development typeface flag is optional and validated without changing legacy indices', () => {
  const library = empty();
  assert.equal(validLibrary(library), true);
  library.style.useDevelopmentTypeface = true;
  assert.equal(validLibrary(library), true);
  library.style.useDevelopmentTypeface = 'true';
  assert.equal(validLibrary(library), false);
  library.style.useDevelopmentTypeface = false;
  assert.equal(validLibrary(library), true);
});

test('Book materials and page feedback accept legacy snapshots and validate independently', () => {
  const library = empty();
  const book = {id: 'b', title: '책', author: ''};
  library.books = [book];
  assert.equal(validLibrary(library), true);
  Object.assign(book, {coverIndex: 2, paperIndex: 3});
  Object.assign(library.style, {pageMotion: false, pageSound: true, writingSound: true});
  assert.equal(validLibrary(library), true);
  for (const [target, key, invalid] of [
    [book, 'coverIndex', 3],
    [book, 'paperIndex', -1],
    [library.style, 'pageMotion', 1],
    [library.style, 'pageSound', 'true'],
    [library.style, 'writingSound', 1],
  ]) {
    const valid = target[key];
    target[key] = invalid;
    assert.equal(validLibrary(library), false);
    target[key] = valid;
  }
});

test('Independent book details accept legacy defaults and validate every separate choice', () => {
  const library = empty();
  const book = {id:'book', title:'노트', author:''};
  library.books.push(book);
  for (const bookDetails of [{}, {indexTab:{enabled:true,variant:1,tone:2}, recordDivider:{variant:2}, pressedFlower:{variant:1,tone:1,placement:2}}, {ribbon:{enabled:false,variant:1,tone:2},dateStamp:{enabled:true,variant:2,tone:3}}]) {
    library.style.bookDetails = bookDetails;
    book.detailOverrides = bookDetails;
    assert.equal(validLibrary(library), true);
  }
  for (const bookDetails of [null, [], {ribbon:{enabled:'yes'}}, {pencil:{variant:3}}, {binding:{tone:-1}}, {dateStamp:{tone:1.5}}, {unknown:{}}, {pressedFlower:{placement:3}}, {pressedFlower:{placement:null}}]) {
    library.style.bookDetails = bookDetails;
    assert.equal(validLibrary(library), false);
    delete library.style.bookDetails;
    book.detailOverrides = bookDetails;
    assert.equal(validLibrary(library), false);
  }
});

test('Account isolation, compare-and-swap, malformed writes and real file reopen', async () => {
  const dir=mkdtempSync(join(tmpdir(),'writing-human-server-')), file=join(dir,'cloud.db');
  let db = new SQLiteD1(file);
  try {
    db.db.exec('CREATE TABLE sync_libraries (user_id TEXT PRIMARY KEY, revision INTEGER NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');
    const env = {DB: db};
    assert.equal((await worker.fetch(request(null),env)).status,401);
    assert.equal((await worker.fetch(request('a','PUT',{baseRevision:0,library:empty()},undefined,'https://evil.test'),env)).status,403);
    assert.equal((await worker.fetch(request('a','PUT',{baseRevision:0,library:{...empty(),sync:{token:'secret'}}}),env)).status,400);
    assert.equal((await worker.fetch(request('a','PUT',{baseRevision:0,library:empty()}),env)).status,200);
    let cloud = await (await worker.fetch(request('a'),env)).json();
    assert.equal(cloud.revision,1);
    assert.equal((await (await worker.fetch(request('b'),env)).json()).revision,0);
    const one = empty(); one.books = [{id:'book',title:'동기화된 책',author:'나',owner:'필명'}];
    one.records = [{id:'record',bookId:'book',title:'필사',source:''}];
    one.pages = [{id:'page',recordId:'record',number:1,text:'한글 문장',base:0,extent:2,scroll:0,writtenOn:'2026-11-10',pencilMarks:[{start:0,end:2}]}];
    one.style.bookDetails = {ribbon:{enabled:true,variant:1,tone:2},pencil:{enabled:false,variant:2,tone:3}};
    assert.equal((await worker.fetch(request('a','PUT',{baseRevision:1,library:one}),env)).status,200);
    const stale=await worker.fetch(request('a','PUT',{baseRevision:1,library:empty()}),env);
    assert.equal(stale.status,409);
    assert.equal((await stale.json()).library.books[0].title,'동기화된 책');
    const switched = request('b','PUT',{baseRevision:0,library:one});
    switched.headers.set('x-writing-human-account','a');
    assert.equal((await worker.fetch(switched,env)).status,412);
    assert.equal((await (await worker.fetch(request('b'),env)).json()).revision,0);
    const invalid=empty(); invalid.records=[{id:'bad',bookId:'missing',title:'기록',source:''}];
    assert.equal((await worker.fetch(request('a','PUT',{baseRevision:2,library:invalid}),env)).status,400);
    db.close(); db=new SQLiteD1(file);
    cloud=await (await worker.fetch(request('a'),{DB:db})).json();
    assert.equal(cloud.revision,2); assert.equal(cloud.library.books[0].title,'동기화된 책');
    assert.equal(cloud.library.books[0].owner,'필명');
    assert.equal(cloud.library.pages[0].writtenOn,'2026-11-10');
    assert.deepEqual(cloud.library.pages[0].pencilMarks,[{start:0,end:2}]);
    assert.deepEqual(cloud.library.style.bookDetails,one.style.bookDetails);
    assert.equal((await (await worker.fetch(request('b'),{DB:db})).json()).library,null);
  } finally { db.close(); rmSync(dir,{recursive:true,force:true}); }
});

test('Two simultaneous clients cannot both overwrite the same revision', async()=>{
  const db=new SQLiteD1(':memory:');
  db.db.exec('CREATE TABLE sync_libraries (user_id TEXT PRIMARY KEY, revision INTEGER NOT NULL, payload TEXT NOT NULL, updated_at TEXT NOT NULL)');
  try {
    await worker.fetch(request('a','PUT',{baseRevision:0,library:empty()}),{DB:db});
    const results=await Promise.all([worker.fetch(request('a','PUT',{baseRevision:1,library:empty()}),{DB:db}),worker.fetch(request('a','PUT',{baseRevision:1,library:empty()}),{DB:db})]);
    assert.deepEqual(results.map(r=>r.status).sort(),[200,409]);
  } finally { db.close(); }
});


test('Multiple anchored originals retain independent text and photo snapshots', () => {
  const library = empty();
  library.records = [{id: 'r', bookId: null, title: '글', source: ''}];
  const original = {id: 'original', text: '원문', citation: '출처', photoId: 'a'.repeat(64)};
  const link = {id: 'link-a', start: 1, source: '원문', citation: '출처', paragraph: 0, sourceOffset: 0, attached: true, original};
  library.pages = [{id: 'p', recordId: 'r', number: 1, text: '글쓰기', base: 1, extent: 1, scroll: 0, passages: [link, {...link, id: 'link-b', start: 2}]}];
  assert.equal(validLibrary(library), true);
  for (const invalid of [{attached: false}, {original: {...original, photoId: 'broken'}}, {referenceOnly: 'true'}, {start: 4}]) {
    library.pages[0].passages = [{...link, ...invalid}];
    assert.equal(validLibrary(library), false);
  }
  library.pages[0].passages = [{...link, original: undefined}];
  delete library.pages[0].passages[0].original;
  assert.equal(validLibrary(library), true);
});


test('Explicit writing titles retain their marker and reject invalid marker types', () => {
  const library = empty();
  const record = {id: 'r', bookId: null, title: '필사 7', source: '', titleIsManual: true};
  library.records = [record];
  assert.equal(validLibrary(library), true);
  for (const invalid of ['true', 1, null, {}]) {
    record.titleIsManual = invalid;
    assert.equal(validLibrary(library), false);
  }
});

test('Optional note schedules are validated and linked to existing pages', () => {
  const library = empty();
  library.records = [{id:'r', bookId:null, title:'노트', source:''}];
  library.pages = [{id:'p', recordId:'r', number:1, text:'내일 치과', base:0, extent:0, scroll:0}];
  library.noteSchedules = [{id:'p:entry', pageId:'p', title:'치과', date:'2026-12-21', minute:600, modifiedAt:1}];
  assert.equal(validLibrary(library), true);
  library.noteSchedules[0].date = '2026-02-30';
  assert.equal(validLibrary(library), false);
  library.noteSchedules = [{id:'p:entry', pageId:'p', title:'내 생일', date:'2027-01-21', kind:'birthday', yearly:true, modifiedAt:2}];
  assert.equal(validLibrary(library), true);
  library.noteSchedules[0].kind = 'unknown';
  assert.equal(validLibrary(library), false);
  library.noteSchedules[0].kind = 'birthday';
  library.noteSchedules[0].weekly = true;
  assert.equal(validLibrary(library), false);
  delete library.noteSchedules[0].weekly;
  library.noteSchedules[0].endDate = '2027-01-22';
  assert.equal(validLibrary(library), false);
  library.noteSchedules = [{id:'p:entry', pageId:'p', deleted:true, modifiedAt:2}];
  assert.equal(validLibrary(library), true);
  library.noteSchedules[0].pageId = 'missing';
  assert.equal(validLibrary(library), false);
});
