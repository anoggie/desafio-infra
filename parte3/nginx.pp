package { 'nginx':
    ensure => installed,
}

file { '/tmp/puppet-test.txt':
    ensure  => file,
    content => "Arquivo gerenciado pelo Puppet\n",
}

service { 'nginx':
    ensure => running,
    enable => true,
    require => Package['nginx'],
}
