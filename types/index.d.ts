export type Progress = { learned: string[]; skipped: string[]; isHidden: boolean }
export type Own = { maps: { mode: string; key: string; want: string }[]; replaced: string[]; sections: [string, [string, string, boolean][]][] }
export type LastEdit = { id: string; open: string }

declare module 'claude-code' {
  interface PluginState {
    'nvim-coach': {
      progress: Shaped<Progress>
      tab: number
      own: Shaped<Own>
      lastEdit: Shaped<LastEdit | null>
    }
  }
}
