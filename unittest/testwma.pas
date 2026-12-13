unit testWma;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fpcunit, testutils, testregistry, testdecorator, testreader, basetag, file_wma, tag_wma;

type


  TWmaTestSetup = class(TReaderTestSetup)
  protected
    function GetFileName: string; override;
    function GetClass: TTagReaderClass; override;
  end;

  TWmaTest = class(TReaderTest)
  protected
    function CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean; override;
  published
    procedure TestFilePropertiesSizeAfterSave;
  end;


implementation

function TWmaTestSetup.GetFileName: string;
begin
  Result := TEST_PATH+'sample-wma.wma';
end;

function TWmaTestSetup.GetClass: TTagReaderClass;
begin
  Result := TwmaReader;
end;

{ TWmaTest }

function TWmaTest.CreateUnusedTag(ATags: TTags; out UnusedKey, UnusedVal: string): boolean;
begin
  UnusedKey := 'WM/CUSTOM_UNUSED_TAG';
  UnusedVal := 'KeepMeWma123';
  ATags.SetFrameValue(UnusedKey, UnusedVal, TWMAFrame);
  Result := True;
end;

procedure TWmaTest.TestFilePropertiesSizeAfterSave;
const
  WMA_FILE_PROPERTIES_GUID: TGUID = '{8CABDCA1-A947-11CF-8EE4-00C00C205365}';
  WMA_DATA_OBJECT_GUID: TGUID = '{75B22636-668E-11CF-A6D9-00AA0062CE6C}';
var
  WorkCopy, OutCopy: string;
  Src, Dst: TFileStream;
  Reader: TWMAReader;
  Edited: TCommonTags;
  Header: TWMaHeader;
  SubObj: TObjectHeader;
  FileSizeInProps, DataObjPos: QWord;
  i: integer;
  FoundFileProps: boolean;
begin
  WorkCopy := GetTempFileName('', 'ovotag_wma_src_') + '.wma';
  OutCopy := GetTempFileName('', 'ovotag_wma_out_') + '.wma';
  Reader := nil;
  try
    Src := TFileStream.Create(TEST_PATH + 'sample-wma.wma', fmOpenRead or fmShareDenyNone);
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

    Reader := TWMAReader.Create(WorkCopy);
    Edited := Reader.GetCommonTags;
    Edited.Title := StringOfChar('W', 400);
    Reader.SetCommonTags(Edited);
    AssertTrue(Reader.SaveToFile(OutCopy));
    FreeAndNil(Reader);

    Src := TFileStream.Create(OutCopy, fmOpenRead or fmShareDenyNone);
    try
      Src.ReadBuffer(Header, SizeOf(Header));
      FoundFileProps := False;
      FileSizeInProps := 0;
      for i := 0 to integer(LEtoN(Header.ObjectCount)) - 1 do
      begin
        Src.ReadBuffer(SubObj, SizeOf(SubObj));
        SubObj.ObjectSize := LEtoN(SubObj.ObjectSize);
        if IsEqualGUID(SubObj.ObjectID, WMA_FILE_PROPERTIES_GUID) then
        begin
          Src.Seek(16, soFromCurrent); // skip File ID GUID
          Src.ReadBuffer(FileSizeInProps, SizeOf(FileSizeInProps));
          FileSizeInProps := LEtoN(FileSizeInProps);
          FoundFileProps := True;
          Src.Seek(SubObj.ObjectSize - SizeOf(SubObj) - 24, soFromCurrent);
        end
        else
          Src.Seek(SubObj.ObjectSize - SizeOf(SubObj), soFromCurrent);
      end;
      AssertTrue(FoundFileProps);
      AssertEquals(int64(Src.Size), int64(FileSizeInProps));

      // Header ObjectSize must land directly on the ASF Data Object GUID
      DataObjPos := LEtoN(Header.ObjectHeader.ObjectSize);
      AssertEquals(int64(DataObjPos), Src.Position);
      Src.ReadBuffer(SubObj, SizeOf(SubObj));
      AssertTrue(IsEqualGUID(SubObj.ObjectID, WMA_DATA_OBJECT_GUID));
    finally
      Src.Free;
    end;
  finally
    Reader.Free;
    if FileExists(WorkCopy) then DeleteFile(WorkCopy);
    if FileExists(OutCopy) then DeleteFile(OutCopy);
  end;
end;

initialization
  RegisterTestDecorator(TWmaTestSetup, TWmaTest);
end.
