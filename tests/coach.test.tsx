import { expect, mock, test } from 'claude-code/testing'
import { GROUPS, GROUP_SIZE, KEYS, search } from '../hooks/keys'

const BAND = {
  plugin: 'nvim-coach', component: 'AbovePrompt', requestId: 'band',
  props: { hasSurvey: false, isCollapsed: false, isWorking: false, maxRows: 10, bodyColumns: 100 },
} as const

test('日本語でキーを探せる', () => {
  const top = (q: string) => search(q)[0]?.id
  expect(top('行を消したい')).toBe('dd')
  expect(top('単語を書き換えたい')).toBe('ciw')
  expect(top('関数の中身を全部消したい')).toBe('dib')
  expect(top('保存したい')).toBe('save')
  expect(top('終了したい')).toBe('quit')
  expect(top('元に戻したい')).toBe('undo')
  expect(top('コピーしたい')).toBe('yy')
  expect(top('貼り付け')).toBe('paste')
  expect(top('一括置換')).toBe('replace')
  expect(top('コメントアウトしたい')).toBe('comment')
  expect(top('ファイルの最後に行きたい')).toBe('ggG')
  expect(top('文字が打てない')).toBe('insert')
  expect(top('関数の定義に飛びたい')).toBe('def')
  expect(top('関数一覧を見たい')).toBe('outline')
  expect(top('どこで使われているか探したい')).toBe('refs')
  expect(top('次のエラーに行きたい')).toBe('diag')
  expect(top('ciw')).toBe('ciw')
  expect(top('w')).toBe('word')
  expect(search('天気を教えて').length).toBe(0)
  expect(new Set(KEYS.map(k => k.id)).size).toBe(KEYS.length)
})

test('覚えた・別のキー・隠すが効く', async ($, on) => {
  mock.store(on)
  await $.command.run({ command: 'nvim-coach', args: 'on' } as never)
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ ...BAND, surface } as never)
    const text = async () => JSON.stringify(await ui.find({ type: 'Text', text: /Neovim/ }))
    const first = await text()
    await ui.press({ key: 'learned' })
    const second = await text()
    expect(second === first).toBe(false)
    await ui.press({ key: 'skip' })
    expect((await text()) === second).toBe(false)
    await ui.unmount()
  }
  const ui = await $.ui.mount({ ...BAND, surface: 'terminal' } as never)
  await ui.press({ key: 'hide' })
  expect(await ui.find({ key: 'learned' })).toBeUndefined()
  await ui.unmount()
})

test('編集の下に、変わった行を開くコマンドが出る', async ($, on) => {
  mock.store(on)
  on('session.cwd', () => ({ value: '/w' }))
  on('ui.render', ($, e) => { const { Text } = $.ui.resolve(e); return <Text>engine</Text> })
  let path = '/w/src/app.ts'
  on('tool.call', () => ({ result: { filePath: path, structuredPatch: [{ oldStart: 40, oldLines: 4, newStart: 40, newLines: 4, lines: [' a', ' b', '-c', '+d', ' e'] }] } }) as never)
  const row = async (id: string) => {
    const ui = await $.ui.mount({ plugin: 'nvim-coach', component: 'ToolUse', requestId: id, surface: 'terminal',
      props: { tool_use_id: id, tool: 'Edit', input: {}, isRunning: false, isErrored: false, isInterrupted: false } } as never)
    const hit = await ui.find({ type: 'Text', text: /nvim/ })
    await ui.unmount()
    return hit?.text
  }
  const edit = (id: string) => $.tool.call({ tool: 'Edit', tool_use_id: id, file_path: path, old_string: 'c', new_string: 'd' } as never)
  await $.command.run({ command: 'nvim-coach', args: 'on' } as never)
  await edit('one')
  expect(await row('one')).toMatch(/nvim \+42 src\/app\.ts/)
  path = "/w/it's here.md"
  await edit('two')
  expect(await row('two')).toContain(`nvim +42 -- 'it'\\''s here.md'`)
  expect(await row('one')).toBeUndefined()
})

test('一覧パネルが開き、見出しで切り替わる。1キー表示は最初は出ない', async ($, on) => {
  let opened = ''
  on('ui.render', ($, e) => { const { Text } = $.ui.resolve(e); return <Text>engine</Text> })
  on('ui.open', (_, e) => { opened = JSON.stringify(e); return { value: { isPlaced: true } } })
  await $.command.run({ command: 'nvim-keys', args: '' } as never)
  expect(opened).toContain('nvim-keys')
  expect(GROUPS.length * GROUP_SIZE).toBe(KEYS.length)
  for (const surface of ['terminal', 'desktop', 'vscode', 'mobile'] as const) {
    const ui = await $.ui.mount({ plugin: 'nvim-coach', component: 'Pane', requestId: 'nvim-keys', surface,
      props: { title: 'k', isFocused: false, bodyColumns: 50, placement: 'dock', scroll: { offset: 0, bodyRows: 30 }, view: {} } } as never)
    for (let i = 0; i < GROUPS.length; i++) {
      await ui.press({ key: `tab-${i}` })
      for (const one of KEYS.slice(i * GROUP_SIZE, (i + 1) * GROUP_SIZE)) {
        expect(await ui.find({ type: 'Text', text: one.want })).toBeDefined()
      }
    }
    await ui.press({ key: 'tab-0' })
    expect(await ui.find({ type: 'Text', text: /単語を書き換える/ })).toBeUndefined()
    await ui.unmount()
  }
  const band = await $.ui.mount({ ...BAND, surface: 'terminal' } as never)
  expect(await band.find({ key: 'learned' })).toBeUndefined()
  await band.unmount()
})

test('/nvim-setup は新規・更新・削除ができ、別人のファイルとリンクには触らない', async ($, on) => {
  const P = '/c/nvim/plugin/nvim-coach.lua'
  const files: Record<string, string> = {}
  let isLink = false
  let nvim = { exitCode: 0, stdout: '1\n/c/nvim', stderr: '' }
  on('process.run', () => ({ value: nvim }) as never)
  on('fs.exists', (_, e) => ({ value: (e as { path: string }).path in files }) as never)
  on('fs.stat', () => ({ value: { kind: 'file', size: 1, mtimeMs: 0, isLink, version: 1 } }) as never)
  on('fs.read', (_, e) => {
    const path = (e as { path: string }).path
    return { value: files[path] ?? '-- nvim-coach: new' } as never
  })
  on('fs.write', (_, e) => {
    const { path, ...rest } = e as unknown as { path: string }
    files[path] = Object.values(rest).find(v => typeof v === 'string' && v.startsWith('--')) as string
    return { value: undefined } as never
  })
  on('fs.remove', (_, e) => { delete files[(e as { path: string }).path]; return { value: undefined } as never })
  const run = async (args = '') => (await $.command.run({ command: 'nvim-setup', args } as never)).text ?? ''

  expect(await run()).toContain('入れました')
  expect(files[P]).toBe('-- nvim-coach: new')
  expect(await run()).toContain('最新です')
  files[P] = '-- nvim-coach: old'
  expect(await run()).toContain('最新にしました')
  expect(await run('remove')).toContain('削除しました')
  expect(P in files).toBe(false)
  files[P] = '-- mine'
  expect(await run()).toContain('別のファイル')
  expect(await run('remove')).toContain('別のファイル')
  expect(files[P]).toBe('-- mine')
  isLink = true
  expect(await run()).toContain('リンク')
  isLink = false
  nvim = { exitCode: 0, stdout: '0\n/c/nvim', stderr: '' }
  expect(await run()).toContain('古い')
  nvim = { exitCode: 127, stdout: '', stderr: '' }
  expect(await run()).toContain('見つかりません')
})

test('自分の設定を読み取って一覧と検索に出す。変更済みの標準キーは案内しない', async ($, on) => {
  let saved = JSON.stringify({ maps: [{ mode: '操作中', key: 'Space ff', want: 'ファイル検索' }], replaced: ['p'], sections: [['探す', [['Space ff', 'ファイル検索', true]]]] })
  on('ui.open', () => ({ value: { isPlaced: true } }))
  on('process.run', () => ({ value: { exitCode: 0, stdout: '/s/nvim', stderr: '' } }) as never)
  on('fs.read', (_, e) => {
    expect((e as { path: string }).path).toBe('/s/nvim/nvim-coach.json')
    return { value: saved } as never
  })
  const run = async (args: string) => (await $.command.run({ command: 'nvim-keys', args } as never)).text ?? ''
  const pane = () => $.ui.mount({ plugin: 'nvim-coach', component: 'Pane', requestId: 'nvim-keys', surface: 'terminal',
    props: { title: 'k', isFocused: false, bodyColumns: 50, placement: 'dock', scroll: { offset: 0, bodyRows: 30 }, view: {} } } as never)

  expect(await run('ファイルを検索したい')).toContain('Space ff  ファイル検索（自分の設定）')
  expect((await run('貼り付けたい')).startsWith('p  ')).toBe(false)
  await run('')
  let ui = await pane()
  expect(await ui.find({ type: 'Text', text: /Space ff/ })).toBeDefined()
  await ui.press({ key: 'tab-2' })
  expect(await ui.find({ type: 'Text', text: /自分で設定しています/ })).toBeDefined()
  await ui.unmount()

  saved = 'こわれたファイル'
  await run('')
  ui = await pane()
  expect(await ui.find({ type: 'Text', text: /まずこれだけ/ })).toBeDefined()
  await ui.press({ key: 'tab-own' })
  expect(await ui.find({ type: 'Text', text: /まだ読み取っていません/ })).toBeDefined()
  await ui.unmount()
})
