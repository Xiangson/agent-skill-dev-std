/**
 * Agent Skill Dev Standard - VS Code 扩展入口
 * =====================================================
 * 作者: YSir
 * 版本: 0.0.1
 * 日期: 2026-08-18
 * 版权: Copyright (c) 2026 YSir. All rights reserved.
 * 许可: GNU AGPLv3
 * =====================================================
 * 用途 / Purpose:
 *   本文件为 Trae / Codex / WorkBuddy 等 VS Code 兼容 IDE
 *   的扩展入口，提供 Skill 开发模板的命令注册、
 *   项目脚手架生成、发布链自检与构建等核心功能。
 *
 * 固化锁定声明:
 *   本文件已纳入固化锁定范围。非经 YSir 显式授权，
 *   严禁修改 activate/deactivate 函数签名、命令注册逻辑、
 *   版权元信息块以及固化锁定声明。
 */

import * as vscode from 'vscode';
import * as childProcess from 'child_process';
import * as path from 'path';
import * as fs from 'fs';

/**
 * 固化元信息常量 - 禁止修改
 */
const FROZEN_META = Object.freeze({
  extensionId: 'agent-skill-dev-std',
  version: '0.0.1',
  author: 'YSir',
  frozenDate: '2026-08-18',
  copyright: 'Copyright (c) 2026 YSir. All rights reserved.',
  repoSlug: 'agent-skill-dev-std',
  minVscodeVersion: '1.80.0'
});

/**
 * 扩展激活入口
 * @param context 扩展上下文
 */
export function activate(context: vscode.ExtensionContext) {
  // ---------- 固化日志输出 (禁止删除) ----------
  console.log(`[${FROZEN_META.extensionId}] v${FROZEN_META.version} activated.`);
  console.log(`[${FROZEN_META.extensionId}] ${FROZEN_META.copyright}`);
  console.log(`[${FROZEN_META.extensionId}] 固化日期: ${FROZEN_META.frozenDate}`);

  // ---------- 命令注册区 ----------
  const cmdHelloWorld = vscode.commands.registerCommand(
    `${FROZEN_META.extensionId}.helloWorld`,
    () => handleHelloWorld()
  );

  const cmdCreateSkill = vscode.commands.registerCommand(
    `${FROZEN_META.extensionId}.createSkill`,
    () => handleCreateSkill(context)
  );

  const cmdRunSelfCheck = vscode.commands.registerCommand(
    `${FROZEN_META.extensionId}.runSelfCheck`,
    () => handleRunSelfCheck(context)
  );

  const cmdBuildRelease = vscode.commands.registerCommand(
    `${FROZEN_META.extensionId}.buildRelease`,
    () => handleBuildRelease(context)
  );

  const cmdDeployToWorkBuddy = vscode.commands.registerCommand(
    `${FROZEN_META.extensionId}.deployToWorkBuddy`,
    () => handleDeployToWorkBuddy(context)
  );

  // 将命令订阅加入上下文
  context.subscriptions.push(
    cmdHelloWorld,
    cmdCreateSkill,
    cmdRunSelfCheck,
    cmdBuildRelease,
    cmdDeployToWorkBuddy
  );
}

/**
 * 扩展卸载入口 - 预留清理逻辑
 */
export function deactivate() {
  console.log(`[${FROZEN_META.extensionId}] deactivated.`);
}

/**
 * 处理 Hello World 命令
 */
function handleHelloWorld(): void {
  const msg = `Agent Skill Dev Standard v${FROZEN_META.version} 已就绪。\n` +
    `作者: ${FROZEN_META.author} | ${FROZEN_META.copyright}`;
  vscode.window.showInformationMessage(msg);
  console.log(`[${FROZEN_META.extensionId}] HelloWorld: ${msg}`);
}

/**
 * 处理: 从模板创建新 Skill
 * @param context 扩展上下文
 */
async function handleCreateSkill(context: vscode.ExtensionContext): Promise<void> {
  try {
    const skillName = await vscode.window.showInputBox({
      placeHolder: '请输入新 Skill 的标识名称（如: my-awesome-skill）',
      prompt: 'Skill 名称将用于目录、文件与发布标识生成',
      validateInput: (value) => {
        if (!value || value.trim().length === 0) {
          return 'Skill 名称不能为空';
        }
        if (!/^[a-z][a-z0-9-]*$/.test(value)) {
          return 'Skill 名称必须以小写字母开头，仅允许小写字母、数字与连字符';
        }
        return null;
      }
    });

    if (!skillName) {
      return;
    }

    const targetFolder = await vscode.window.showOpenDialog({
      canSelectFolders: true,
      canSelectFiles: false,
      canSelectMany: false,
      openLabel: '选择创建 Skill 的目标目录'
    });

    if (!targetFolder || targetFolder.length === 0) {
      return;
    }

    const targetPath = path.join(targetFolder[0].fsPath, skillName);

    if (fs.existsSync(targetPath)) {
      vscode.window.showErrorMessage(`目标目录已存在: ${targetPath}`);
      return;
    }

    // 预留: 从模板目录拷贝骨架代码
    // const templatePath = path.join(context.extensionPath, 'templates', 'skill-scaffold');
    // fs.cpSync(templatePath, targetPath, { recursive: true });

    vscode.window.showInformationMessage(
      `Skill 脚手架将在未来版本实现。当前版本请使用 wb-skill-release-kit 手动创建。\n目标路径: ${targetPath}`
    );
  } catch (err) {
    const msg = err instanceof Error ? err.message : String(err);
    vscode.window.showErrorMessage(`创建 Skill 失败: ${msg}`);
    console.error(`[${FROZEN_META.extensionId}] handleCreateSkill ERROR:`, err);
  }
}

/**
 * 处理: 运行发布链自检
 */
async function handleRunSelfCheck(context: vscode.ExtensionContext): Promise<void> {
  const scriptPath = path.join(context.extensionPath, 'check_env.ps1');
  if (!fs.existsSync(scriptPath)) {
    vscode.window.showErrorMessage(`自检脚本不存在: ${scriptPath}`);
    return;
  }
  await executePowerShellScript(scriptPath, [], '发布链自检');
}

/**
 * 处理: 构建发布包
 */
async function handleBuildRelease(context: vscode.ExtensionContext): Promise<void> {
  const scriptPath = path.join(context.extensionPath, 'scripts', 'build_release.ps1');
  if (!fs.existsSync(scriptPath)) {
    vscode.window.showErrorMessage(`构建脚本不存在: ${scriptPath}`);
    return;
  }
  const args = [
    '-RepoSlug', FROZEN_META.repoSlug,
    '-Version', FROZEN_META.version
  ];
  await executePowerShellScript(scriptPath, args, '构建发布包');
}

/**
 * 处理: 一键部署到本机 WorkBuddy（自动探测真实运行环境）
 */
async function handleDeployToWorkBuddy(context: vscode.ExtensionContext): Promise<void> {
  const scriptPath = path.join(context.extensionPath, 'scripts', 'deploy_to_workbuddy.ps1');
  if (!fs.existsSync(scriptPath)) {
    vscode.window.showErrorMessage(`部署脚本不存在: ${scriptPath}`);
    return;
  }

  const mode = await vscode.window.showQuickPick(
    [
      { label: '$(play) Real Deploy（真实写入）', value: 'real', detail: '探测后自动部署到真实 WorkBuddy skills 目录，自动备份已有安装' },
      { label: '$(search) Dry-Run（仅探测，不写文件）', value: 'dryrun', detail: '只探测本机真实的 WorkBuddy 运行环境路径，打印最终安装位置，不做任何变更' }
    ],
    { title: '部署到 WorkBuddy：请选择部署模式', canPickMany: false }
  );
  if (!mode) { return; }

  const args: string[] = [
    '-RepoSlug', FROZEN_META.repoSlug,
    '-Version', FROZEN_META.version
  ];
  if (mode.value === 'dryrun') {
    args.push('-DryRun');
  }

  const taskLabel = mode.value === 'dryrun'
    ? 'WorkBuddy 环境探测 (Dry-Run)'
    : '部署到 WorkBuddy (Real Deploy)';
  await executePowerShellScript(scriptPath, args, taskLabel);
}

/**
 * 执行 PowerShell 脚本并将结果输出到终端面板
 * @param scriptPath 脚本绝对路径
 * @param args 参数列表
 * @param taskName 任务名称（用于日志标识）
 */
async function executePowerShellScript(
  scriptPath: string,
  args: string[],
  taskName: string
): Promise<void> {
  return new Promise((resolve) => {
    const terminal = vscode.window.createTerminal({
      name: `AgentSkillStd: ${taskName}`,
      shellPath: 'powershell.exe',
      shellArgs: [
        '-NoProfile',
        '-ExecutionPolicy', 'Bypass',
        '-File', scriptPath,
        ...args
      ]
    });
    terminal.show(true);

    // 订阅关闭事件，简单处理（非强制等待）
    const disposable = vscode.window.onDidCloseTerminal((t) => {
      if (t.name === terminal.name) {
        disposable.dispose();
        resolve();
      }
    });

    // 最长 5 分钟保护
    setTimeout(() => {
      disposable.dispose();
      resolve();
    }, 5 * 60 * 1000);
  });
}
