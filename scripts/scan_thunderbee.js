const fs = require('fs');
const path = require('path');
const { execSync } = require('child_process');

const baseDir = 'C:\\Users\\User\\Documents\\work\\thunderbee';
const subdirs = fs.readdirSync(baseDir).filter(f => fs.statSync(path.join(baseDir, f)).isDirectory());

console.log('Thunderbee subdirectories found:');
subdirs.forEach(dir => {
  const fullPath = path.join(baseDir, dir);
  const gitDir = path.join(fullPath, '.git');
  if (fs.existsSync(gitDir)) {
    try {
      const remote = execSync('git remote -v', { cwd: fullPath, encoding: 'utf8' }).trim().split('\n')[0] || '';
      const branch = execSync('git branch --show-current', { cwd: fullPath, encoding: 'utf8' }).trim();
      console.log(`- ${dir}: Git Repo -> ${remote} (Branch: ${branch})`);
    } catch (e) {
      console.log(`- ${dir}: Git error -> ${e.message}`);
    }
  } else {
    console.log(`- ${dir}: No .git folder`);
  }
});
