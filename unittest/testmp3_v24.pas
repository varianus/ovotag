unit testmp3_v24;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_mp3, tag_id3v2, CommonFunctions;

type

  { TMP3TestSetup }

  TMp3TestSetupv24 = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  { TMp3Testv24 }

  TMp3Testv24 = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  published
    procedure TestExtraComment;
    procedure TestBitRate;
    procedure TestChannelMode;
    procedure TestSampling;
    procedure TestClearedFramesAndSizeSync;
  end;


implementation

{ TMP3TestSetup }

function TMp3TestSetupv24.GetFileName: string;
begin
  Result := TEST_PATH + 'sample-mp3-v2.4.mp3';
end;

function TMp3TestSetupv24.GetClass: TTagReaderClass;
begin
  Result := TMP3Reader;
end;

{ TMp3Testv24 }

function TMp3Testv24.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'TPUB';
  UnusedVal := 'OvoTag Unused Publisher v24';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TID3Frame);
  Result := True;
end;

procedure TMp3Testv24.TestExtraComment;
var
  i: integer;
  Comment: string;
  CommentNo:integer;
begin
  CommentNo:=0;
  for i := 0 to Tags.Tags.Count - 1 do
    if Tags.Tags.Frames[i] is TID3FrameComment then
      with Tags.Tags.Frames[i] as TID3FrameComment do
        begin
          Comment := AsString;
          if LanguageID = 'ita' then
             begin
               AssertEquals('ID3v1 Comment', Description);
               AssertEquals('à Commento ò', Comment);
               inc(CommentNo);
             end;
          if LanguageID = 'xxx' then
             begin
               AssertEquals(Description,'');
               AssertEquals('à Commento ò', Comment);
               inc(CommentNo);
             end;
          if LanguageID = 'eng' then
             begin
               AssertEquals('ç Description ç', Description);
               AssertEquals('@ Real Comment ì', Comment);
               inc(CommentNo);
             end;

        end;
  AssertEquals(3, CommentNo);
end;

procedure TMp3Testv24.TestBitRate;
begin
  AssertEquals(64, Tags.MediaProperty.BitRate);
end;

procedure TMp3Testv24.TestSampling;
begin
  AssertEquals(44100, Tags.MediaProperty.Sampling);
end;

procedure TMp3Testv24.TestChannelMode;
begin
  AssertEquals('Stereo', Tags.MediaProperty.ChannelMode);
end;

procedure TMp3Testv24.TestClearedFramesAndSizeSync;
var
  WorkCopy, StrayTmp, BackupFile: string;
  Src, Dst: TFileStream;
  Writer, Reloaded: TMP3Reader;
  Edited, ReadBack: TCommonTags;
  Header: TID3Header;
  AudioSync: array[0..1] of byte;
  TagEndPos: int64;
begin
  WorkCopy := GetTempFileName('', 'ovotag_mp3clr_') + '.mp3';
  StrayTmp := ChangeFileExt(WorkCopy, '.~..mp3');
  BackupFile := WorkCopy + '.~bak';
  Writer := nil;
  Reloaded := nil;
  try
    Src := TFileStream.Create(TEST_PATH + 'sample-mp3-v2.4.mp3', fmOpenRead or fmShareDenyNone);
    try
      Dst := TFileStream.Create(WorkCopy, fmCreate or fmOpenReadWrite or fmShareDenyNone);
      try
        Dst.CopyFrom(Src, Src.Size);
      finally
        Dst.Free;
      end;
    finally
      Src.Free;
    end;

    Writer := TMP3Reader.Create(WorkCopy);
    Edited := Writer.GetCommonTags;
    Edited.Title := StringOfChar('X', 2500); // exceed any existing padding to force full rebuild
    Edited.Album := '';
    Edited.AlbumArtist := '';
    Edited.Comment := '';
    Writer.SetCommonTags(Edited);
    AssertTrue(Writer.SaveToFile(WorkCopy));
    FreeAndNil(Writer);

    Src := TFileStream.Create(WorkCopy, fmOpenRead or fmShareDenyNone);
    try
      Src.ReadBuffer(Header, SizeOf(Header));
      AssertEquals(ID3_HEADER_MARKER, Header.Marker);
      TagEndPos := SizeOf(Header) + SyncSafe_Decode(Header.size);
      Src.Seek(TagEndPos, soFromBeginning);
      Src.ReadBuffer(AudioSync[0], 2);
      // Must land cleanly on the MPEG sync word ($FF $Ex/$Fx), not 10 bytes per cleared frame into it
      AssertEquals($FF, AudioSync[0]);
      AssertTrue((AudioSync[1] and $E0) = $E0);
    finally
      Src.Free;
    end;

    Reloaded := TMP3Reader.Create(WorkCopy);
    ReadBack := Reloaded.GetCommonTags;
    AssertEquals(StringOfChar('X', 2500), ReadBack.Title);
    AssertEquals(44100, Reloaded.MediaProperty.Sampling);
    AssertEquals(64, Reloaded.MediaProperty.BitRate);
    AssertEquals(4, trunc(Reloaded.Duration / 1000));
  finally
    Reloaded.Free;
    Writer.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(StrayTmp) then DeleteFile(StrayTmp);
    if FileExists(BackupFile) then DeleteFile(BackupFile);
  end;
end;

initialization
  RegisterTestDecorator(TMP3TestSetupv24, TMp3Testv24);
end.
