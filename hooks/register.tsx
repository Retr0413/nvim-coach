import { atom, read, update } from 'claude-code'
import type { EngineInterface, Register } from 'claude-code'

import type { LastEdit, Own, Progress } from '../types'
import { GROUPS, GROUP_SIZE, KEYS, search } from './keys'
import type { Key } from './keys'

const START: Progress = { learned: [], skipped: [], isHidden: true }
const progress = atom({ plugin: 'nvim-coach', key: 'progress' } as const, START, { shape: 'progress-1' })
const PANE = 'nvim-keys'
const OWN_TAB = -1
// 見出しの色。Neovim の横の一覧と同じ並び
const HEADS = ['cyan', 'yellow', 'green', 'red', 'blue', 'magenta', 'cyan'] as const
const tab = atom({ plugin: 'nvim-coach', key: 'tab' } as const, 0)
const NO_OWN: Own = { maps: [], replaced: [], sections: [] }
const own = atom({ plugin: 'nvim-coach', key: 'own' } as const, NO_OWN, { shape: 'own-2' })
const lastEdit = atom({ plugin: 'nvim-coach', key: 'lastEdit' } as const, null, { shape: 'edit-1' })

type Hunk = { newStart: number; lines: readonly string[] }

// 差分の前後の文脈行を飛ばし、実際に変わった最初の行を返す
const changedLine = (hunks: readonly Hunk[] | undefined) => {
  const hunk = hunks?.[0]
  if (!hunk) return 1
  const before = hunk.lines.findIndex(line => /^[+-]/.test(line))
  return Math.max(1, hunk.newStart + Math.max(0, before))
}

const openCommand = (path: string, cwd: string, line: number) => {
  const near = path.startsWith(`${cwd}/`) ? path.slice(cwd.length + 1) : path
  const safe = /^[\w./@%+,:-]+$/.test(near) && !/^[-+]/.test(near)
  return `nvim +${line} ${safe ? near : `-- '${near.replace(/'/g, `'\\''`)}'`}`
}

const remember = async ($: EngineInterface, id: string, result: unknown) => {
  const out = result as { filePath?: string; structuredPatch?: Hunk[]; staged?: boolean } | undefined
  if (!out?.filePath || out.staged) return
  const edit: LastEdit = {
    id,
    open: openCommand(out.filePath, await $.session.cwd(), changedLine(out.structuredPatch)),
  }
  await update($, lastEdit, () => edit)
}

// 覚えていないキーを順番に出す。「別のキー」で飛ばしたものは最後に回す
const current = (now: Progress): Key | undefined => {
  const left = KEYS.filter(one => !now.learned.includes(one.id))
  return left.find(one => !now.skipped.includes(one.id)) ?? left[0]
}

const change = async ($: EngineInterface, edit: (now: Progress) => Progress) => {
  await update($, progress, edit)
  await $.store.set('progress', await read($, progress))
}

// このファイルが置いたものかどうかの目印。別人のファイルは上書きも削除もしない
const MARK = '-- nvim-coach:'
const ASK_NVIM = 'io.write(vim.fn.has("nvim-0.9"), "\\n", vim.fn.stdpath("config"))'

// Neovim 側の早見表が残した「実際に有効なキー」を読む。まだ無ければ空
const loadOwn = async ($: EngineInterface): Promise<Own> => {
  try {
    const { stdout } = await $.process.run([
      'nvim', '--headless', '-u', 'NONE', '-i', 'NONE', '-c', 'lua io.write(vim.fn.stdpath("state"))', '-c', 'qa!',
    ])
    const saved = JSON.parse(await $.fs.read(`${stdout.trim()}/nvim-coach.json`)) as Partial<Own>
    return {
      maps: Array.isArray(saved.maps) ? saved.maps : [],
      replaced: Array.isArray(saved.replaced) ? saved.replaced : [],
      sections: Array.isArray(saved.sections) ? saved.sections : [],
    }
  } catch {
    return NO_OWN
  }
}

const setup = async ($: EngineInterface, isRemoving: boolean): Promise<string> => {
  // 置き場所は環境ごとに違うので、Neovim 自身に聞く
  const asked = await $.process
    .run(['nvim', '--headless', '-u', 'NONE', '-i', 'NONE', '-c', `lua ${ASK_NVIM}`, '-c', 'qa!'])
    .catch(() => undefined)
  if (!asked || asked.exitCode !== 0) {
    return 'Neovimが見つかりません。先に入れてから、もう一度 /nvim-setup を実行してください。\nMacの場合: brew install neovim'
  }
  const [isNew, config] = asked.stdout.trim().split(/\r?\n/)
  if (isNew !== '1' || !config) {
    return 'Neovimが古いため使えません（0.9以上が必要）。\nMacの場合: brew upgrade neovim'
  }

  const path = `${config}/plugin/nvim-coach.lua`
  const isThere = await $.fs.exists(path)
  if (isThere && (await $.fs.stat(path)).isLink) {
    return `リンクで導入済みなので、何も変更していません。\n場所: ${path}`
  }
  const now = isThere ? await $.fs.read(path) : undefined
  if (now !== undefined && !now.startsWith(MARK)) {
    return `同じ名前の別のファイルがあるため、何も変更していません。\n場所: ${path}`
  }
  if (isRemoving) {
    if (now === undefined) return '早見表は入っていません。'
    await $.fs.remove(path)
    return `早見表を削除しました。ほかの設定は変更していません。\n削除したファイル: ${path}`
  }
  const latest = await $.fs.read(`${$.plugin.root}/nvim/nvim-coach.lua`)
  if (now === latest) return '早見表は導入済みで、最新です。nvim を起動すると画面の下に出ます。'
  await $.fs.write(path, latest)
  return [
    now === undefined ? '早見表を入れました。今ある設定は変更していません。' : '早見表を最新にしました。',
    `場所: ${path}`,
    '',
    'nvim を起動すると、画面の下に早見表が出ます（開いているものは開き直してください）。',
    '  :Keys      全部の一覧を開く',
    '  :KeysBar   早見表を出す・消す',
    'やめるとき: /nvim-setup remove',
  ].join('\n')
}

const line = (one: Key) => one.id.startsWith('own-') ? `${one.key}  ${one.want}（自分の設定）` : `${one.key}  ${one.want}\n   VSCodeなら: ${one.vscode}\n   覚え方: ${one.tip}`

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    const saved = (await $.store.get('progress')) as Partial<Progress> | undefined
    await update($, progress, () => ({ ...START, ...saved }))
    await $.command.register({
      name: 'nvim-keys',
      description: 'Neovimのショートカット一覧を横に表示。やりたいことを続けて書くと検索（例: /nvim-keys 行を消したい）',
    })
    await $.command.register({
      name: 'nvim-setup',
      description: 'Neovimの画面の下に早見表を出す設定を入れる（remove で削除）',
    })
    await $.command.register({
      name: 'nvim-coach',
      description: 'キーを1つずつ覚えるモード。on / off / reset で開始・停止・最初から',
    })
    return next(e)
  })

  on('command.run', { command: 'nvim-keys' }, async ($, e) => {
    const query = e.args.trim()
    const mine = await loadOwn($)
    await update($, own, () => mine)
    if (query === '') {
      await update($, tab, () => (mine.sections.length > 0 ? OWN_TAB : 0))
      await $.ui.open({ id: PANE, title: 'Neovim ショートカット' })
      return { text: 'Neovimのショートカット一覧を開きました。' }
    }
    const ownKeys: Key[] = mine.maps.map((one, i) => ({
      id: `own-${i}`, key: one.key, want: one.want, vscode: '', tip: '', words: '',
    }))
    const standard = KEYS.filter(one => !mine.replaced.includes(one.key))
    const found = [...search(query, ownKeys), ...search(query, standard)]
    return {
      text:
        found.length > 0
          ? found.map(line).join('\n\n')
          : `「${query}」に合うキーは手元の一覧にありません。\nClaudeに「Neovimで${query}」と聞いてみてください。`,
    }
  })

  on('command.run', { command: 'nvim-setup' }, async ($, e) => {
    const word = e.args.trim()
    if (word !== '' && word !== 'remove') return { text: '使い方: /nvim-setup または /nvim-setup remove' }
    try {
      return { text: await setup($, word === 'remove') }
    } catch (error) {
      return { text: `うまくいきませんでした: ${error instanceof Error ? error.message : String(error)}` }
    }
  })

  on('command.run', { command: 'nvim-coach' }, async ($, e) => {
    const word = e.args.trim()
    if (word === 'off') {
      await change($, now => ({ ...now, isHidden: true }))
      return { text: 'Neovimコーチを隠しました。/nvim-coach on で戻せます。' }
    }
    if (word === 'on') {
      await change($, now => ({ ...now, isHidden: false }))
      return { text: 'Neovimコーチを表示します。' }
    }
    if (word === 'reset') {
      await change($, () => START)
      return { text: '最初のキーに戻しました。' }
    }
    const now = await read($, progress)
    const done = KEYS.filter(one => now.learned.includes(one.id))
    const today = current(now)
    return {
      text: [
        `覚えたキー: ${done.length} / ${KEYS.length}`,
        done.map(one => `  ${one.key}  ${one.want}`).join('\n'),
        today ? `いまのキー:\n${line(today)}` : '全部覚えました。',
      ]
        .filter(Boolean)
        .join('\n'),
    }
  })

  on('ui.render', { component: 'Pane', requestId: PANE }, async ($, e) => {
    const { Box, Button, Text } = $.ui.resolve(e)
    const shown = await read($, tab)
    const mine = await read($, own)
    return (
      <Box flexDirection="column">
        <Box gap="sm" flexWrap="wrap">
          <Button
            key="tab-own"
            hotkey="0"
            label="よく使う"
            plain
            dimColor={shown !== OWN_TAB}
            onPress={() => update($, tab, () => OWN_TAB)}
          />
          {GROUPS.map((name, i) => (
            <Button
              key={`tab-${i}`}
              hotkey={String(i + 1)}
              label={name}
              plain
              dimColor={i !== shown}
              onPress={() => update($, tab, () => i)}
            />
          ))}
        </Box>
        <Text> </Text>
        {shown === OWN_TAB && mine.sections.length === 0 && (
          <Text dimColor>まだ読み取っていません。/nvim-setup のあと、nvim を一度開いて閉じてください。</Text>
        )}
        {shown === OWN_TAB &&
          mine.sections.map(([title, items], i) => (
            <Box flexDirection="column" marginBottom={1}>
              <Text bold color={HEADS[i % HEADS.length]}>{`▌${title}`}</Text>
              {items.map(([key, want, isOwn]) => (
                <Box>
                  <Box width={20} flexShrink={0}>
                    <Text bold color={isOwn ? 'magenta' : undefined}>{`  ${key}`}</Text>
                  </Box>
                  <Text>{want}</Text>
                </Box>
              ))}
            </Box>
          ))}
        {shown === OWN_TAB && mine.sections.length > 0 && <Text dimColor>紫のキーは自分の設定です</Text>}
        {shown !== OWN_TAB && <Text bold>{`■ ${GROUPS[shown]}`}</Text>}
        {shown !== OWN_TAB && KEYS.slice(shown * GROUP_SIZE, (shown + 1) * GROUP_SIZE).map(one => (
          <Box flexDirection="column">
            <Text>
              <Text bold color="cyan">{one.key}</Text>  {one.want}
            </Text>
            <Text dimColor>{`   VSCode: ${one.vscode}`}</Text>
            <Text dimColor>{`   ${mine.replaced.includes(one.key) ? '※ 自分で設定しています（「自分の設定」を見てください）' : one.tip}`}</Text>
          </Box>
        ))}
        <Text> </Text>
        <Text dimColor>探すとき: /nvim-keys 行を消したい</Text>
      </Box>
    )
  })

  // 編集の結果を見るだけで、内容の変更や許可の判断はしない
  on('tool.call', { tool: 'Edit' }, async ($, e, next) => {
    const ran = await next(e)
    if (ran.deny === undefined && ran.isError !== true) await remember($, e.tool_use_id, ran.result)
    return ran
  }).catch((_, e, next) => next(e))
  on('tool.call', { tool: 'Write' }, async ($, e, next) => {
    const ran = await next(e)
    if (ran.deny === undefined && ran.isError !== true) await remember($, e.tool_use_id, ran.result)
    return ran
  }).catch((_, e, next) => next(e))

  // 直近の編集 1 件にだけ出す。全部の行に出すとうるさい
  on('ui.render', { component: 'ToolUse' }, async ($, e, next) => {
    const edit = await read($, lastEdit)
    if (edit?.id !== e.props.tool_use_id || (await read($, progress)).isHidden) return next(e)

    const { Box, Text } = $.ui.resolve(e)
    return (
      <Box flexDirection="column">
        {await next(e)}
        <Text dimColor>  Neovimで見る: {edit.open}  （閉じるときは Esc → :q Enter）</Text>
      </Box>
    )
  })

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const now = await read($, progress)
    const one = current(now)
    if (e.props.hasSurvey || now.isHidden || !one) return next(e)

    const { Box, Button, Text } = $.ui.resolve(e)
    return (
      <Box gap="sm" flexWrap="wrap">
          <Text>
            <Text dimColor>Neovim {now.learned.length + 1}/{KEYS.length}</Text>  <Text bold>{one.key}</Text>  {one.want}
            <Text dimColor>  VSCodeなら {one.vscode}</Text>
          </Text>
          <Button
            key="learned"
            label="覚えた"
            onPress={() => change($, was => ({ ...was, learned: [...new Set([...was.learned, one.id])] }))}
          />
          <Button
            key="skip"
            label="別のキー"
            dimColor
            onPress={() =>
              change($, was => {
                const left = KEYS.filter(k => !was.learned.includes(k.id)).map(k => k.id)
                const skipped = [...new Set([...was.skipped, one.id])]
                return { ...was, skipped: left.every(id => skipped.includes(id)) ? [] : skipped }
              })
            }
          />
          <Button key="hide" label="隠す" dimColor onPress={() => change($, was => ({ ...was, isHidden: true }))} />
      </Box>
    )
  })
}
