const { execSync } = require('child_process');

try {
  const raw = execSync('echo y | plink.exe -ssh tidcadmin@45.125.131.24 -pw tidcadmin "docker service ls"', { encoding: 'utf8' });
  const lines = raw.split('\n');
  const matched = lines.filter(line => line.toLowerCase().includes('thunderbee'));
  console.log('Matched Docker Swarm Services for thunderbee:');
  console.log(matched.length ? matched.join('\n') : 'None found on Swarm');
} catch (err) {
  console.error('Error running plink:', err.message);
}
