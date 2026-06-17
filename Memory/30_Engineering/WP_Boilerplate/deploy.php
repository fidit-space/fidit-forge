<?php
namespace Deployer;

require 'recipe/common.php';

// Project name
set('application', 'PROJECT_NAME_PLACEHOLDER');

// Because this is a monorepo, we will use rsync to push the built assets from GitHub Actions
// rather than having the server run git clone on the entire master vault.
require 'contrib/rsync.php';

set('rsync_src', __DIR__);
set('rsync_dest', '{{release_path}}');

// Ignore non-essential files when uploading to the server
set('rsync', [
    'exclude' => [
        '.git',
        '.github',
        '.ddev',
        'tests',
        'node_modules',
        'deploy.php',
        'README.md',
    ],
    'exclude-file' => false,
    'include' => [],
    'include-file' => false,
    'filter' => [],
    'filter-file' => false,
    'filter-perdir' => false,
    'flags' => 'rz',
    'options' => ['delete'],
    'timeout' => 300,
]);

// Shared files/dirs between deploys
add('shared_files', ['.env']);
add('shared_dirs', ['web/app/uploads']);

// Writable dirs by web server
add('writable_dirs', ['web/app/uploads']);

// Hosts
host('staging')
    ->set('hostname', 'staging.yourdomain.com')
    ->set('remote_user', 'deployer')
    ->set('deploy_path', '/var/www/PROJECT_NAME_PLACEHOLDER');

// Custom Task: Deploy Monorepo Subdirectory
task('deploy', [
    'deploy:info',
    'deploy:setup',
    'deploy:lock',
    'deploy:release',
    'rsync', // Uploads the PROJECT_NAME_PLACEHOLDER directory from the CI runner
    'deploy:shared',
    'deploy:writable',
    'deploy:symlink',
    'deploy:unlock',
    'deploy:cleanup',
    'deploy:success'
]);

// Handle deploy failure
after('deploy:failed', 'deploy:unlock');
