namespace KL3DAuto.Gui
{
    internal enum ShutdownAction
    {
        None,
        StartCountdown,
        CancelCountdown,
        RunShutdown
    }

    // OFF-01: Lớp quyết định tắt máy thuần (không WinForms, không Process, không tự đọc đồng hồ).
    internal sealed class ShutdownGuard
    {
        public const long EMPTY_NEED_MS = 20000;
        public const long MAX_GAP_MS = 5000;
        public const int COUNTDOWN_SEC = 60;

        public bool HadGame { get; private set; }
        public bool Counting { get; private set; }
        public bool BySchedule { get; private set; }
        public int Left { get; private set; }

        private bool _hasEmptySince;
        private long _emptySinceMs;
        private long _lastEmptyMs;

        // Gọi mỗi nhịp TickCore: xác nhận trống đủ 20 giây liên tục mới mở bảng đếm.
        public ShutdownAction Tick(long nowMs, bool armed, bool gameAlive, bool exitPending, bool loginPending)
        {
            if (gameAlive) HadGame = true;
            if (Counting) return ShutdownAction.None;

            bool empty = armed && HadGame && !gameAlive && !exitPending && !loginPending;
            if (!empty)
            {
                ResetEmpty();
                return ShutdownAction.None;
            }

            if (!_hasEmptySince)
            {
                _hasEmptySince = true;
                _emptySinceMs = nowMs;
                _lastEmptyMs = nowMs;
                return ShutdownAction.None;
            }

            long gap = nowMs - _lastEmptyMs;
            if (gap < 0 || gap > MAX_GAP_MS || nowMs < _emptySinceMs)
            {
                // Auto bị treo, máy vừa ngủ dậy hoặc đồng hồ lùi: tính lại mốc trống.
                _emptySinceMs = nowMs;
                _lastEmptyMs = nowMs;
                return ShutdownAction.None;
            }

            _lastEmptyMs = nowMs;
            if (nowMs - _emptySinceMs >= EMPTY_NEED_MS)
            {
                HadGame = false;
                Counting = true;
                BySchedule = false;
                Left = COUNTDOWN_SEC;
                ResetEmpty();
                return ShutdownAction.StartCountdown;
            }

            return ShutdownAction.None;
        }

        // Gọi mỗi giây khi bảng đếm đang mở.
        public ShutdownAction CountdownSecond(bool gameAlive, bool loginPending)
        {
            if (!Counting) return ShutdownAction.None;

            if (!BySchedule && (gameAlive || loginPending))
            {
                Counting = false;
                HadGame = true;
                ResetEmpty();
                return ShutdownAction.CancelCountdown;
            }

            Left--;
            if (Left <= 0)
            {
                Counting = false;
                ResetEmpty();
                return ShutdownAction.RunShutdown;
            }

            return ShutdownAction.None;
        }

        // Bắt đầu đếm theo hẹn giờ; trả true nếu cần mở bảng mới.
        public bool StartSchedule()
        {
            if (!Counting)
            {
                Counting = true;
                BySchedule = true;
                Left = COUNTDOWN_SEC;
                ResetEmpty();
                return true;
            }
            if (!BySchedule)
            {
                BySchedule = true;
                return false;
            }
            return false;
        }

        public void UserCancel()
        {
            Counting = false;
            BySchedule = false;
            ResetEmpty();
        }

        public void ResetEmpty()
        {
            _hasEmptySince = false;
            _emptySinceMs = 0;
            _lastEmptyMs = 0;
        }
    }
}
