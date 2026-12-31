using System;

namespace KL3DAuto.Gui
{
    internal enum IdleStep
    {
        None,
        Unstick,
        Act
    }

    // QB-21: Bộ đếm đứng im thuần C# (không đọc đồng hồ, không đụng form).
    // Tự gỡ tối đa 3 lần trước khi chuyển sang hành động (Act) đúng 1 lần.
    internal sealed class IdleGuard
    {
        public const int MAX_UNSTICK = 3;
        public const int ANCHOR_RADIUS = 2;
        public const int RESET_MOVE_RADIUS = 5;

        public int Count { get; private set; }
        public bool FirstOfEpisode { get; private set; }

        private DateTime _lastNow = DateTime.MinValue;
        private DateTime _since = DateTime.MinValue;
        private int _anchorScene = int.MinValue;
        private int _anchorX;
        private int _anchorY;
        private string _anchorStatus = string.Empty;

        private bool _acted;
        private int _unstickScene = int.MinValue;
        private int _unstickX;
        private int _unstickY;
        private DateTime _lastUnstickAt = DateTime.MinValue;
        private string _actedStatus = string.Empty;

        internal static string NormalizeStatus(string status)
        {
            if (string.IsNullOrEmpty(status)) return string.Empty;
            if (status.IndexOf("_MOVING", StringComparison.Ordinal) >= 0
                || status.IndexOf("_DI_VONG", StringComparison.Ordinal) >= 0
                || status.IndexOf("_LEN_NGUA", StringComparison.Ordinal) >= 0
                || status.IndexOf("_KET_HAN", StringComparison.Ordinal) >= 0
                || status.IndexOf("_KET_CUNG", StringComparison.Ordinal) >= 0)
                return "DI_CHUYEN";
            return status;
        }

        private static bool WithinDist(int x1, int y1, int x2, int y2, int radius)
        {
            long dx = (long)x1 - x2;
            long dy = (long)y1 - y2;
            long r = radius;
            return dx * dx + dy * dy <= r * r;
        }

        private void ClearEpisode()
        {
            Count = 0;
            _acted = false;
            _unstickScene = int.MinValue;
            _unstickX = 0;
            _unstickY = 0;
            _lastUnstickAt = DateTime.MinValue;
            _actedStatus = string.Empty;
        }

        public void Reset()
        {
            ClearEpisode();
            FirstOfEpisode = false;
            _lastNow = DateTime.MinValue;
            _since = DateTime.MinValue;
            _anchorScene = int.MinValue;
            _anchorX = 0;
            _anchorY = 0;
            _anchorStatus = string.Empty;
        }

        public IdleStep Update(DateTime now, int scene, int x, int y, string status, bool waiting, int idleMin)
        {
            FirstOfEpisode = false;
            if (_lastNow != DateTime.MinValue && now < _lastNow)
            {
                Reset();
                return IdleStep.None;
            }
            _lastNow = now;
            if (idleMin < 1) idleMin = 1;

            string norm = NormalizeStatus(status);

            if (Count > 0 || _acted)
            {
                bool resetEpisode = false;
                if (_unstickScene != int.MinValue && scene != _unstickScene)
                    resetEpisode = true;
                else if (_unstickScene != int.MinValue && !WithinDist(x, y, _unstickX, _unstickY, RESET_MOVE_RADIUS))
                    resetEpisode = true;
                else if (!_acted && _lastUnstickAt != DateTime.MinValue && (now - _lastUnstickAt).TotalMinutes >= 2.0 * idleMin)
                    resetEpisode = true;
                else if (_acted && !string.Equals(norm, _actedStatus, StringComparison.Ordinal))
                    resetEpisode = true;

                if (resetEpisode)
                    ClearEpisode();
            }

            if (waiting)
            {
                _since = DateTime.MinValue;
                return IdleStep.None;
            }

            bool sameAnchor = (_since != DateTime.MinValue
                && scene == _anchorScene
                && WithinDist(x, y, _anchorX, _anchorY, ANCHOR_RADIUS)
                && string.Equals(norm, _anchorStatus, StringComparison.Ordinal));
            if (!sameAnchor)
            {
                _anchorScene = scene;
                _anchorX = x;
                _anchorY = y;
                _anchorStatus = norm;
                _since = now;
                return IdleStep.None;
            }

            if ((now - _since).TotalMinutes < idleMin)
                return IdleStep.None;

            if (Count < MAX_UNSTICK)
            {
                Count++;
                FirstOfEpisode = (Count == 1);
                _since = now;
                _anchorScene = scene;
                _anchorX = x;
                _anchorY = y;
                _anchorStatus = norm;
                _unstickScene = scene;
                _unstickX = x;
                _unstickY = y;
                _lastUnstickAt = now;
                return IdleStep.Unstick;
            }

            if (!_acted)
            {
                _acted = true;
                _actedStatus = norm;
                return IdleStep.Act;
            }

            return IdleStep.None;
        }
    }
}
