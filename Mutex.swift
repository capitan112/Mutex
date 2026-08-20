//
//  Mutex.swift

import Foundation

protocol Lock: AnyObject {
    func lock()
    func unlock()
    @discardableResult
    func tryLock() -> Bool
}

final class Mutex: Lock, @unchecked Sendable {

    private var mutex = pthread_mutex_t()

    init(recursive: Bool = false) {
        var attr = pthread_mutexattr_t()
        pthread_mutexattr_init(&attr)
        defer { pthread_mutexattr_destroy(&attr) }

        if recursive {
            pthread_mutexattr_settype(&attr, Int32(PTHREAD_MUTEX_RECURSIVE))
        }

        let result = pthread_mutex_init(&mutex, &attr)
        precondition(result == 0, "pthread_mutex_init failed: \(result)")
    }

    deinit {
        let result = pthread_mutex_destroy(&mutex)
        assert(result == 0, "pthread_mutex_destroy failed: \(result)")
    }

    func lock() {
        let result = pthread_mutex_lock(&mutex)
        assert(result == 0, "pthread_mutex_lock failed: \(result)")
    }

    func unlock() {
        let result = pthread_mutex_unlock(&mutex)
        assert(result == 0, "pthread_mutex_unlock failed: \(result)")
    }

    @discardableResult
    func tryLock() -> Bool {
        pthread_mutex_trylock(&mutex) == 0
    }
}

extension Lock {
    @discardableResult
    func withLock<T>(_ body: () throws -> T) rethrows -> T {
        lock()
        defer { unlock() }
        return try body()
    }
}

final class UnfairMutex: Lock, @unchecked Sendable {
    private var _lock = os_unfair_lock()

    func lock() {
        os_unfair_lock_lock(&_lock)
    }

    func unlock() {
        os_unfair_lock_unlock(&_lock)
    }

    @discardableResult
    func tryLock() -> Bool {
        os_unfair_lock_trylock(&_lock)
    }
}

