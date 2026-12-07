<?php
/**
 * Snippets for app/etc/env.php - merge into your existing file, don't replace it.
 * Values are examples: change hosts, ports, databases and passwords.
 */
return [

    // ---------------------------------------------------------------------
    // Default cache in Redis (single web node)
    // ---------------------------------------------------------------------
    'cache' => [
        'frontend' => [
            'default' => [
                'id_prefix' => 'm2_',
                'backend' => 'Magento\\Framework\\Cache\\Backend\\Redis',
                'backend_options' => [
                    'server' => '127.0.0.1',
                    'port' => '6379',
                    'database' => '0',
                    'password' => '',
                    'compress_data' => '1',
                ],
            ],
            // Only needed if you do NOT use Varnish for full page cache:
            // 'page_cache' => [
            //     'id_prefix' => 'm2_',
            //     'backend' => 'Magento\\Framework\\Cache\\Backend\\Redis',
            //     'backend_options' => [
            //         'server' => '127.0.0.1', 'port' => '6379', 'database' => '1', 'compress_data' => '0',
            //     ],
            // ],
        ],
    ],

    // ---------------------------------------------------------------------
    // Alternative for several web nodes: L2 cache
    // A local copy on each node (/dev/shm), kept in sync through Redis.
    // ---------------------------------------------------------------------
    // 'cache' => [
    //     'frontend' => [
    //         'default' => [
    //             'backend' => '\\Magento\\Framework\\Cache\\Backend\\RemoteSynchronizedCache',
    //             'backend_options' => [
    //                 'remote_backend' => '\\Magento\\Framework\\Cache\\Backend\\Redis',
    //                 'remote_backend_options' => [
    //                     'persistent' => 0,
    //                     'server' => 'redis-cache.internal',
    //                     'port' => '6379',
    //                     'database' => '0',
    //                     'password' => '',
    //                     'compress_data' => '1',
    //                 ],
    //                 'local_backend' => 'Cm_Cache_Backend_File',
    //                 'local_backend_options' => [
    //                     'cache_dir' => '/dev/shm/',
    //                 ],
    //             ],
    //             'frontend_options' => [
    //                 'write_control' => false,
    //             ],
    //         ],
    //     ],
    // ],

    // ---------------------------------------------------------------------
    // Sessions in Redis - use a SEPARATE instance (or at least database)
    // ---------------------------------------------------------------------
    'session' => [
        'save' => 'redis',
        'redis' => [
            'host' => '127.0.0.1',
            'port' => '6380',              // separate instance from the cache
            'password' => '',
            'timeout' => '2.5',
            'persistent_identifier' => '',
            'database' => '0',
            'compression_threshold' => '2048',
            'compression_library' => 'gzip',
            'log_level' => '1',
            'max_concurrency' => '20',     // raise on busy stores to avoid "session lock" waits
            'break_after_frontend' => '5',
            'break_after_adminhtml' => '30',
            'first_lifetime' => '600',
            'bot_first_lifetime' => '60',
            'bot_lifetime' => '7200',
            'disable_locking' => '0',
            'min_lifetime' => '60',
            'max_lifetime' => '2592000',
        ],
    ],

    // ---------------------------------------------------------------------
    // Message queue consumers started by cron
    // ---------------------------------------------------------------------
    'cron_consumers_runner' => [
        'cron_run' => true,
        'max_messages' => 10000,
        'consumers' => [],                // empty = all consumers
    ],
    'queue' => [
        'consumers_wait_for_messages' => 0,  // exit when the queue is empty
    ],
];
