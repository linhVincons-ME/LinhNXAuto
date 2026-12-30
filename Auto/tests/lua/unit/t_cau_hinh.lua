-- Chạy sau cfg_bat.lua (mọi ô tích) hoặc cfg_tat.lua (mọi ô bỏ tích) do GuiTests sinh từ chính MainForm.
local want = CFG_BAT
local n, sai = 0, ""
local function C(ten, v) n = n + 1 if (v == true) ~= want then sai = sai .. " " .. ten end end
C("TN", ModThuongNhan.Config.Enabled) C("KD", ModKyNangSong.Config.Enabled) C("KK", ModKyNangSong.Config.KhaiKhoang) C("HD", ModKyNangSong.Config.HaiDuoc)
C("TT", ModKyNangSong.Config.TrongTrot) C("AT", ModAcTacAcBa.Config.EnabledAcTac) C("AB", ModAcTacAcBa.Config.EnabledAcBa) C("QB", ModQBang.Config.Enabled)
C("CD", ModCheDuoc.Config.Enabled) C("SM", ModSuMon.Config.Enabled) C("KC", ModKyCuoc.Config.Enabled) C("TC", ModTucCau.Config.Enabled)
C("LT", ModLinhThu.Config.Enabled) C("BTD", ModTangBaoDo.Config.Enabled) C("CP", ModCauPhuc.Config.Enabled) C("Q1", ModQ12.Config.Q1) C("Q2", ModQ12.Config.Q2)
C("VTTui", ModVeThanh.Config.DayTui) C("VTMua", ModVeThanh.Config.MuaThieu) C("VTSua", ModVeThanh.Config.SuaDo) C("VTMau", ModVeThanh.Config.TriLieu)
C("Q3", ModQ12.Config.Q3) C("RunFast", KL3DAuto.RunFast) C("Ngua", ModKyNangSong.Config.UseMount) C("QBTuMua", ModQBang.Config.TuMua) C("SeqOn", KL3DAuto.Seq and KL3DAuto.Seq.on)
T("GUI-CFG-02 " .. (want and "bat" or "tat") .. " het: " .. n .. " o toi dung module", sai == "", sai)
T("GUI-CFG-03 ten cay co dau, nhay, gach cheo con nguyen", ModKyNangSong.Config.TTPlantName == "Q" .. string.char(34, 92) .. KL3DUI.ToGame("ấ"), ModKyNangSong.Config.TTPlantName)
T("GUI-CFG-04 Trung Ac, Chinh tuyen luon tat", ModTrungAc.Config.Enabled == false and ModChinhTuyen.Config.Enabled == false)
T("GUI-CFG-05 Seq.order du 12 viec", KL3DAuto.Seq and type(KL3DAuto.Seq.order) == "table" and table.getn(KL3DAuto.Seq.order) == 12, tostring(KL3DAuto.Seq and type(KL3DAuto.Seq.order) == "table" and table.getn(KL3DAuto.Seq.order)))
print("TONG dat " .. OKN .. " hong " .. BADN)
