import { CanvasDiffView, UsageStats, WorkspaceEntryItem, formatUsageSummary, parseTabularPreview } from '../platform/CanvasModel'
import { displayAuditStep, toolLabel } from '../platform/Navigation'
import { displayFileName } from './ChatPresentation'
import { DataGridPreview, DiffBlockView } from './ApprovalCard'
import { MarkdownMessage } from './MarkdownMessage'

const INK = $r('app.color.theme_ink')
const MUTED = $r('app.color.theme_muted')
const ACCENT = $r('app.color.theme_accent')
const PRIMARY = $r('app.color.theme_primary')
const ON_PRIMARY = $r('app.color.theme_on_primary')
const SURFACE = $r('app.color.theme_surface')
const PANEL = $r('app.color.theme_panel')
const CANVAS = $r('app.color.theme_canvas')
const LINE = $r('app.color.theme_line')
const DANGER = $r('app.color.theme_danger')

@ComponentV2
export struct DesktopCanvas {
  @Param activeTab: string = 'canvas'
  @Param closable: boolean = false
  @Param mobile: boolean = false
  @Param busy: boolean = false
  @Param running: boolean = false
  @Param hasWorkspace: boolean = false
  @Param folderName: string = ''
  @Param currentDir: string = '.'
  @Param hasAgentsGuide: boolean = false
  @Param entries: WorkspaceEntryItem[] = []
  @Param artifact: string = ''
  @Param artifactText: string = ''
  @Param canExportArtifact: boolean = false
  @Param pendingTool: string = ''
  @Param pendingDiff?: CanvasDiffView = undefined
  @Param pendingTable: string[][] = []
  @Param steps: string[] = []
  @Param usage: UsageStats = { promptTokens: 0, completionTokens: 0, calls: 0 }

  @Event onSelectTab: (tab: string) => void = () => {}
  @Event onClose: () => void = () => {}
  @Event onChooseWorkspace: () => void = () => {}
  @Event onRefreshDir: (dir: string) => void = () => {}
  @Event onOpenFile: (relativePath: string) => void = () => {}
  @Event onInsertReference: (relativePath: string) => void = () => {}
  @Event onPreviewStep: (step: string) => void = () => {}
  @Event onExportArtifact: () => void = () => {}
  @Event onCopyText: (text: string) => void = () => {}

  @Local showRawSource: boolean = false

  @Computed
  get tabularRows(): string[][] {
    return parseTabularPreview(this.artifact, this.artifactText)
  }

  @Computed
  get isMarkdownFile(): boolean {
    const lower = this.artifact.toLowerCase()
    return lower.endsWith('.md') || lower.endsWith('.markdown')
  }

  private parentDirectory(): string {
    if (!this.currentDir || this.currentDir === '.') return '.'
    const slash = this.currentDir.lastIndexOf('/')
    return slash < 0 ? '.' : this.currentDir.slice(0, slash)
  }

  @Builder
  tabButton(id: string, label: string) {
    Button(label, { type: ButtonType.Normal })
      .layoutWeight(1)
      .height(34)
      .fontSize(13)
      .fontWeight(this.activeTab === id ? FontWeight.Bold : FontWeight.Medium)
      .fontColor(this.activeTab === id ? ON_PRIMARY : INK)
      .backgroundColor(this.activeTab === id ? PRIMARY : SURFACE)
      .borderRadius(9)
      .padding({ left: 6, right: 6 })
      .onClick(() => this.onSelectTab(id))
  }

  @Builder
  canvasPane() {
    Scroll() {
      Column({ space: 12 }) {
        if (this.pendingTool && (this.pendingDiff || this.pendingTable.length > 0)) {
          Column({ space: 8 }) {
            Row({ space: 6 }) {
              Text('待确认变更预览  ·  ' + toolLabel(this.pendingTool))
                .fontSize(13).fontWeight(FontWeight.Bold).fontColor($r('app.color.theme_warning')).layoutWeight(1)
            }.width('100%')
            if (this.pendingDiff && this.pendingDiff.lines.length > 0) {
              DiffBlockView({ diff: this.pendingDiff, maxHeightVp: 360 })
            } else if (this.pendingTable.length > 0) {
              DataGridPreview({ rows: this.pendingTable, maxHeightVp: 360 })
            }
          }.width('100%').padding(11).backgroundColor($r('app.color.theme_warning_surface')).borderRadius(13)
        }

        if (this.artifact) {
          Column({ space: 10 }) {
            Row({ space: 6 }) {
              Image($r('app.media.ha_file')).width(18).height(18).fillColor(ACCENT).accessibilityLevel('no')
              Text(this.artifact).fontSize(14).fontWeight(FontWeight.Bold).fontColor(INK)
                .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            }.width('100%')

            Row({ space: 6 }) {
              if (this.tabularRows.length > 0 || this.isMarkdownFile) {
                Button(this.showRawSource ? '结构化视图' : '源文本', { type: ButtonType.Normal })
                  .height(32).fontSize(12).fontColor(ACCENT).backgroundColor(SURFACE).borderRadius(8)
                  .padding({ left: 10, right: 10 })
                  .onClick(() => { this.showRawSource = !this.showRawSource })
              }
              Button('复制内容', { type: ButtonType.Normal })
                .height(32).fontSize(12).fontColor(ACCENT).backgroundColor(SURFACE).borderRadius(8)
                .padding({ left: 10, right: 10 })
                .enabled(!!this.artifactText)
                .onClick(() => this.onCopyText(this.artifactText))
              if (this.canExportArtifact) {
                Button('另存为', { type: ButtonType.Normal })
                  .height(32).fontSize(12).fontColor(ON_PRIMARY).backgroundColor(PRIMARY).borderRadius(8)
                  .padding({ left: 10, right: 10 })
                  .enabled(!this.busy && !this.running)
                  .onClick(() => this.onExportArtifact())
              }
            }.width('100%')

            if (!this.showRawSource && this.tabularRows.length > 0) {
              Text('表格网格视图（支持横向滚动查看宽列）').fontSize(11).fontColor(MUTED).width('100%')
              DataGridPreview({ rows: this.tabularRows, maxHeightVp: 520 })
            } else if (!this.showRawSource && this.isMarkdownFile) {
              Column() {
                MarkdownMessage({ content: this.artifactText, streaming: false, onCopy: (val: string) => this.onCopyText(val) })
              }.width('100%').padding(12).backgroundColor(CANVAS).borderRadius(12).border({ width: 1, color: LINE })
            } else {
              Text(this.artifactText || '文件内容为空。')
                .fontSize(13)
                .lineHeight(21)
                .fontFamily('monospace')
                .fontColor(INK)
                .width('100%')
                .padding(12)
                .backgroundColor(CANVAS)
                .borderRadius(12)
                .border({ width: 1, color: LINE })
                .copyOption(CopyOptions.LocalDevice)
            }
          }.width('100%').alignItems(HorizontalAlign.Start)
        } else if (!this.pendingTool) {
          Column({ space: 8 }) {
            Image($r('app.media.ha_file')).width(28).height(28).fillColor(ACCENT).accessibilityLevel('no')
            Text('并排画布就绪').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
            Text('在「工作区」点选文档、或点击执行记录中的产物，即可在此并排查看表格网格、Markdown 排版与修改 Diff，不遮挡中间对话。')
              .fontSize(13).lineHeight(20).fontColor(MUTED).textAlign(TextAlign.Center)
          }.width('100%').padding({ top: 36, bottom: 24, left: 12, right: 12 }).alignItems(HorizontalAlign.Center)
        }
      }.width('100%').alignItems(HorizontalAlign.Start)
    }.width('100%').layoutWeight(1).align(Alignment.Top)
  }

  @Builder
  filesPane() {
    Column({ space: 10 }) {
      if (!this.hasWorkspace) {
        Column({ space: 10 }) {
          Text('尚未挂载工作区文件夹').fontSize(15).fontWeight(FontWeight.Medium).fontColor(INK)
          Text('挂载本地项目目录后，助手可并行检索多份文档、自动读取 AGENTS.md 项目规范，并在此直接点选预览。')
            .fontSize(13).lineHeight(20).fontColor(MUTED)
          if (!this.mobile) {
            Button('选择本地文件夹', { type: ButtonType.Normal })
              .height(38).fontSize(14).fontWeight(FontWeight.Medium)
              .backgroundColor(PRIMARY).fontColor(ON_PRIMARY).borderRadius(10)
              .padding({ left: 16, right: 16 })
              .enabled(!this.busy && !this.running)
              .onClick(() => this.onChooseWorkspace())
          }
        }.width('100%').padding({ top: 24, left: 8, right: 8 }).alignItems(HorizontalAlign.Start)
      } else {
        Row({ space: 6 }) {
          Text(this.currentDir === '.' ? (this.folderName || '根目录') : this.currentDir)
            .fontSize(13).fontWeight(FontWeight.Bold).fontColor(INK)
            .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
          if (this.currentDir !== '.') {
            Button('上级', { type: ButtonType.Normal })
              .height(30).fontSize(12).fontColor(ACCENT).backgroundColor(SURFACE).borderRadius(8)
              .padding({ left: 9, right: 9 }).enabled(!this.busy)
              .onClick(() => this.onRefreshDir(this.parentDirectory()))
          }
          Button('刷新', { type: ButtonType.Normal })
            .height(30).fontSize(12).fontColor(ACCENT).backgroundColor(SURFACE).borderRadius(8)
            .padding({ left: 9, right: 9 }).enabled(!this.busy)
            .onClick(() => this.onRefreshDir(this.currentDir))
        }.width('100%')

        if (this.hasAgentsGuide) {
          Row({ space: 6 }) {
            Image($r('app.media.ha_check')).width(15).height(15).fillColor(ACCENT).accessibilityLevel('no')
            Text('已识别 AGENTS.md 项目规范，对话时自动载入').fontSize(12).fontColor(ACCENT).layoutWeight(1)
          }.width('100%').padding({ left: 10, right: 10, top: 7, bottom: 7 })
            .backgroundColor($r('app.color.theme_icon_surface')).borderRadius(9)
        }

        if (this.entries.length === 0) {
          Text('当前目录暂无可见文件。').fontSize(13).fontColor(MUTED).width('100%').padding({ top: 12 })
        } else {
          List({ space: 5 }) {
            Repeat<WorkspaceEntryItem>(this.entries).each((row: RepeatItem<WorkspaceEntryItem>) => {
              ListItem() {
                Row({ space: 6 }) {
                  Button({ type: ButtonType.Normal }) {
                    Row({ space: 8 }) {
                      Image(row.item.isDirectory ? $r('app.media.ha_menu') : $r('app.media.ha_file'))
                        .width(17).height(17).fillColor(ACCENT).accessibilityLevel('no')
                      Column({ space: 2 }) {
                        Text(row.item.name + (row.item.isDirectory ? '/' : ''))
                          .fontSize(13).fontWeight(FontWeight.Medium).fontColor(INK)
                          .maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')
                        Text(row.item.sizeLabel).fontSize(11).fontColor(MUTED).width('100%')
                      }.layoutWeight(1).alignItems(HorizontalAlign.Start)
                    }.width('100%')
                  }.layoutWeight(1).constraintSize({ minHeight: 42 }).backgroundColor(Color.Transparent)
                    .padding({ left: 8, right: 6, top: 4, bottom: 4 })
                    .enabled(!this.busy)
                    .onClick(() => {
                      if (row.item.isDirectory) this.onRefreshDir(row.item.relativePath)
                      else this.onOpenFile(row.item.relativePath)
                    })

                  if (!row.item.isDirectory && !this.running) {
                    Button('引用', { type: ButtonType.Normal })
                      .height(30).fontSize(11).fontColor(ACCENT).backgroundColor(CANVAS).borderRadius(7)
                      .padding({ left: 8, right: 8 })
                      .onClick(() => this.onInsertReference(row.item.relativePath))
                  }
                }.width('100%').padding({ right: 6 }).backgroundColor(SURFACE).borderRadius(10)
              }
            }).key((entry: WorkspaceEntryItem): string => entry.relativePath + ':' + entry.sizeLabel)
              .virtualScroll()
          }.width('100%').layoutWeight(1)
        }
      }
    }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
  }

  @Builder
  auditPane() {
    Column({ space: 10 }) {
      Column({ space: 4 }) {
        Text('当前会话 Token 统计').fontSize(12).fontWeight(FontWeight.Bold).fontColor(INK).width('100%')
        Text(formatUsageSummary(this.usage)).fontSize(12).lineHeight(18).fontColor(MUTED).width('100%')
      }.width('100%').padding(10).backgroundColor(SURFACE).borderRadius(11)

      if (!this.steps.length) {
        Text('调用工具后，这里会记录每一步审批结果与已写入的文件。').fontSize(13)
          .lineHeight(21).fontColor(MUTED).width('100%').padding({ top: 6 })
      } else {
        List({ space: 10 }) {
          ForEach(this.steps, (step: string, index: number) => {
            ListItem() {
              if (step.indexOf('   已写入  ') === 8) {
                Button({ type: ButtonType.Normal }) {
                  Row({ space: 8 }) {
                    Image($r('app.media.ha_file')).width(19).height(19).fillColor(ACCENT).accessibilityLevel('no')
                    Text(displayFileName(step.slice(16))).fontSize(13).fontWeight(FontWeight.Medium)
                      .fontColor(INK).layoutWeight(1).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
                    Text('预览').fontSize(12).fontColor(ACCENT)
                  }.width('100%')
                }.width('100%').constraintSize({ minHeight: 40 }).padding({ left: 10, right: 10 })
                  .backgroundColor(SURFACE).borderRadius(10).enabled(!this.running && !this.busy)
                  .onClick(() => this.onPreviewStep(step))
              } else {
                Text(displayAuditStep(step)).width('100%').fontSize(13).lineHeight(20)
                  .fontColor(step.includes('失败') || step.includes('拒绝') || step.includes('修改') ? DANGER : INK)
                  .copyOption(CopyOptions.LocalDevice).padding({ top: 2, bottom: 2 })
              }
            }
          }, (step: string, index: number) => index.toString() + ':' + step)
        }.width('100%').layoutWeight(1)
      }
    }.width('100%').layoutWeight(1).alignItems(HorizontalAlign.Start)
  }

  build() {
    Column({ space: 12 }) {
      Row({ space: 6 }) {
        Text(this.mobile ? '执行记录' : '工作台与画布').fontSize(17).fontWeight(FontWeight.Bold).fontColor(INK).layoutWeight(1)
        if (this.closable) {
          Button({ type: ButtonType.Circle }) {
            Image($r('app.media.ha_close')).width(22).height(22).fillColor(INK)
              .objectFit(ImageFit.Contain).accessibilityLevel('no')
          }.width(40).height(40).padding(0).backgroundColor(Color.Transparent)
            .accessibilityText('收起面板').onClick(() => this.onClose())
        }
      }.width('100%')

      if (!this.mobile) {
        Row({ space: 6 }) {
          this.tabButton('canvas', '画布预览')
          this.tabButton('files', '工作区')
          this.tabButton('audit', '执行与用量')
        }.width('100%')
      }

      Divider().color(LINE)

      if (this.mobile || this.activeTab === 'audit') {
        this.auditPane()
      } else if (this.activeTab === 'files') {
        this.filesPane()
      } else {
        this.canvasPane()
      }
    }.padding(15).height('100%')
      .width(this.mobile ? Math.min(315, 340) : 390)
      .backgroundColor(PANEL)
      .border({ width: { left: this.mobile ? 0 : 1 }, color: LINE })
  }
}
